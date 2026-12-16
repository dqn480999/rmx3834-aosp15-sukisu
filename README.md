# Realme Note 50 (RMX3834), своё ядро 5.15 и AOSP 15 GSI

Тут лежит то, что я поставил на свой Realme Note 50. Стоковый Realme UI 6 на Android 15 (сборка RMX3834export_15_H.08) заменён на AOSP 15 GApps GSI, а в раздел boot залито собранное ядро 5.15.189 с встроенным SukiSU-Nova и SUSFS. В репозитории есть готовые boot-образы, модули, скрипт оптимизации и заметки, как это собрать и поставить.

Телефон после этого работает как обычный Android 15, но без оболочки Realme. Загрузчик разблокирован, root встроен в ядро и сохраняется после перезагрузки.

## Исходные данные

Модель: Realme Note 50, RMX3834, Unisoc Tiger T612 (UMS9230H), 4 ГБ RAM, 64 ГБ.

Сток на момент начала: Android 15, Realme UI, сборка RMX3834export_15_H.08, ядро 5.15.189 с суффиксом `-android13-8-g9490e6a669f5-ab167`, загрузчик заблокирован.

Для этой модели нет официальной разблокировки и нет готовой LineageOS или другой device-specific прошивки. Всё, что реально ставится, это GSI плюс кастомное GKI-ядро.

## Что сделано

1. Загрузчик разблокирован эксплойтом Unisoc CVE-2022-38694 через режим загрузки Spreadtrum. Данные при этом стёрлись.
2. Собрано GKI-ядро 5.15.189 из Android Common Kernel. Версия и суффикс специально совпадают со стоком H.08, чтобы грузились вендорные модули из vendor_boot.
3. В ядро вшиты SukiSU-Nova v3.0.0 (built-in) и SUSFS v2.4.0. SELinux остаётся в Enforcing, а SUSFS подменяет статус загрузчика на locked и green.
4. Через fastbootd прошит AOSP 15 GApps GSI от ponces. Разделы product_a и product_b удалены, чтобы system_a хватило места.
5. Установлены SukiSU Nova, модуль susfs4ksu и модуль realme_note_50_gsi_fixes. Во втором модуле пришлось поправить overlay для system_ext/lib64, иначе ims_bridged не находил libimsbrd.so.
6. Включён ADB Root, классический su через /system/bin/su, а также ro.debuggable и ro.build.type=userdebug, чтобы открылись скрытые пункты в меню разработчика.
7. Сделан скрипт оптимизации: performance-режим CPU и GPU, read_ahead 512, swappiness 100, freezer и compaction включены, лимит кэшированных процессов поднят до 32.
8. Внутрь поставлен Kali NetHunter в chroot. Rootfs лежит в /data/local/nhsystem/kali-arm64, работают nmap, sqlmap, msfconsole и остальные инструменты полного образа.

## Файлы

- `boot/boot-enforcing.img`: ядро с SELinux Enforcing, SukiSU и SUSFS. Рекомендуемый вариант.
- `boot/boot-permissive.img`: то же ядро, но SELinux Permissive. Нужен только для кривых GSI.
- `modules/susfs4ksu-module.zip`: модуль SUSFS для скрытия root и монтирований.
- `modules/realme_note_50_gsi_fix_module_fixed.zip`: фиксы GSI для RMX3834 (яркость, 90 Гц, APN, IMS-библиотеки). Исправлен overlay lib64.
- `modules/ksu_susfs_tools.zip`: утилиты ksu_susfs для командной строки.
- `scripts/99-optimize.sh`: скрипт для /data/adb/service.d, применяет настройки после загрузки.
- `SHA256SUMS.txt`: контрольные суммы файлов.

## Как поставить

Сначала нужен разблокированный загрузчик. Инструкции и инструмент для RMX3834 есть тут: https://github.com/tranducquy0/rmx3834-unlock-kit и https://github.com/TomKing062/CVE-2022-38694_unlock_bootloader. Учти, что разблокировка стирает данные.

### Ядро

```bash
adb reboot fastboot
fastboot flash boot boot-enforcing.img
fastboot reboot
```

После загрузки в SukiSU должно быть написано Built-in и Работает, версия ядра должна совпадать с H.08, а `su -c id` должен вернуть uid=0.

### GSI

Скачай образ AOSP 15 GApps arm64 ab отсюда: https://github.com/ponces/treble_aosp/releases/download/v2025.05.13/aosp-arm64-ab-gapps-15.0-20250513.img.xz (SHA256 файла: a74775acbb9bc91d7f9ef13c4691865bcc37d9bf249c2538dbeec82a13657fa0). Распакуй xz и получишь img размером около 3.7 ГБ.

```bash
adb reboot fastboot
fastboot delete-logical-partition product_a
fastboot delete-logical-partition product_b
fastboot flash system aosp-arm64-ab-gapps-15.0-20250513.img
fastboot -w
fastboot reboot
```

Если system_a уже достаточно большая, удалять product не обязательно. Но на стоке H.08 GSI не влезала без этого.

### Модули

Установи APK SukiSU Nova, затем в менеджере прошей `susfs4ksu-module.zip` и `realme_note_50_gsi_fix_module_fixed.zip`. Или через CLI:

```bash
adb push modules/susfs4ksu-module.zip /data/local/tmp/
adb push modules/realme_note_50_gsi_fix_module_fixed.zip /data/local/tmp/
adb shell su -c "/data/adb/ksud module install /data/local/tmp/susfs4ksu-module.zip"
adb shell su -c "/data/adb/ksud module install /data/local/tmp/realme_note_50_gsi_fix_module_fixed.zip"
adb reboot
```

Скрипт оптимизации:

```bash
adb push scripts/99-optimize.sh /data/adb/service.d/99-optimize.sh
adb shell su -c "chmod 755 /data/adb/service.d/99-optimize.sh"
```

## Root и разрешения

Root встроен в ядро, это не userspace-заглушка. /system/bin/su перенаправляется на ksud, поэтому `su -c id` работает и в ADB, и в приложениях после разрешения.

SukiSU по умолчанию спрашивает разрешение для каждого приложения. В этом проекте в allowlist были добавлены Root Checker, NetHunter, NetHunter Terminal, KeX и shell. Остальным приложениям нужно один раз нажать Разрешить в SukiSU или добавить их вручную.

ADB Root уже включён, поэтому `adb shell` сразу запускается от root. Если хочешь, чтобы обычные приложения тоже получали root без подтверждения, это делается профилями SukiSU или патчем allowlist в ядре, но готовым образом это не проверялось до конца, поэтому в сборку не входит.

## Что работает

- Android 15, AOSP Launcher, Play Store, GMS, Gmail, Фото, Карты, Chrome.
- 90 Гц, плавная яркость, обе камеры на уровне HAL.
- Wi-Fi 5 ГГц и LTE. Проверено на MegaFon, сеть регистрируется.
- SELinux Enforcing, статус загрузчика скрыт.
- После перезагрузки root и ADB Root на месте.

## Что не работает или работает не так

- VoLTE на MegaFon не поднялся. В GSI-фиксах встроенный IMS APK от Android 14 падает на AOSP 15, поэтому com.spreadtrum.ims и watchdog отключены. Звонки должны идти через 2G/3G, это надо проверять на своём номере.
- Нет Realme UI и фирменных приложений Realme. Для кого-то это плюс, для кого-то минус.
- Патч безопасности GSI от 2025-05-05, он старее, чем был в стоке H.08.
- Банковские приложения и приложения с Play Integrity могут ругаться на разблокированный загрузчик и root. SUSFS скрывает часть следов, но не гарантирует прохождение проверок.
- TWRP не ставился, для прошивки используется fastbootd.
- Kali NetHunter работает в chroot. Wi-Fi monitor mode, packet injection, HID и USB Arsenal требуют отдельного NetHunter-ядра, в этом GKI-ядре их нет.

## NetHunter

Скачивал полный rootfs arm64 отсюда: https://kali.download/nethunter-images/current/rootfs/kali-nethunter-rootfs-full-arm64.tar.xz (SHA256: cc677eac68d6699873b1d617dda2957506665e71f9910923584248c80e1ec007).

Приложения ставил из репозитория NetHunter Store: https://store.nethunter.com/repo/. Нужны NetHunter, NetHunter Terminal и KeX. Rootfs распакован в /data/local/nhsystem/kali-arm64. В NetHunter должно быть Running.

## Сборка ядра

Ядро собрано локально на Arch Linux, clang 23.1.7 и lld 23.1.7, без Docker.

База: Android Common Kernel, тег `android13-5.15.189_r00`.

Root: SukiSU-Nova, ветка builtin. SUSFS: ветка `gki-android13-5.15`.

В gki_defconfig добавлены CONFIG_KSU, параметры CONFIG_KSU_SUSFS, CONFIG_ARCH_SPRD, CONFIG_ARM_PSCI_CPUIDLE_DOMAIN, CONFIG_PM_GENERIC_DOMAINS и прочее для нормального сна на UMS9230. В scripts/setlocalversion жёстко прописан суффикс `-android13-8-g9490e6a669f5-ab167`, чтобы совпасть со стоком. В policy/allowlist.c добавлено исключение для UID обычных приложений, чтобы su не требовал профиль на уровне ядра, но в готовом образе это работает только вместе с профилем SukiSU или после отдельной проверки.

Вендорные модули не пересобирались, используются стоковые из vendor_boot. Поэтому версия ядра должна совпадать со стоком до символа.

## Ссылки и благодарности

- GSI: https://github.com/ponces/treble_aosp
- SukiSU: https://github.com/SukiSU-Ultra/SukiSU-Ultra (сейчас проект перенесён в SukiSU-Nova)
- SUSFS: https://gitlab.com/simonpunk/susfs4ksu
- GKI-сборка под Note 50: https://github.com/real-erm/realme-note50-gki-susfs
- GSI-фиксы под Note 50: https://github.com/real-erm/rmx3834_GSI_fixes
- Разблокировка: https://github.com/TomKing062/CVE-2022-38694_unlock_bootloader и https://github.com/tranducquy0/rmx3834-unlock-kit
- Ресурсы по стоку: https://github.com/itsnoly/RealmeNote50-Resources
- Kali NetHunter: https://www.kali.org/get-kali/#kali-mobile

## Предупреждение

Всё делалось на конкретном экземпляре RMX3834export_15_H.08. На другой сборке или модели последствия могут быть другими. Разблокировка и прошивка стирают данные, а при ошибке можно получить кирпич. Стоковые boot и vendor_boot лучше сохранить заранее или скачать из RealmeNote50-Resources.
