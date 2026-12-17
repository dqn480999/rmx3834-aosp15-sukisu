# Realme Note 50 (RMX3834) — AOSP 15 + ядро 5.15.189 SukiSU/SUSFS + полный набор инструментов

Готовая сборка «как из коробки»: AOSP 15 GApps GSI, оптимизированное GKI-ядро 5.15.189 с встроенным root (SukiSU-Nova v3.0.0 + SUSFS v2.4.0), драйверы USB Wi-Fi / SDR / Bluetooth / USB-serial, firmware-overlay, BadUSB, защищённый SSH/SFTP-портал с ПК, установщик старых Android-приложений, Winlator для Windows-программ, Kali NetHunter-инструменты.

**Версия:** v2.0 (2026-12-16).
**Модель:** Realme Note 50 (RMX3834, Unisoc Tiger T612 / UMS9230H, 4 ГБ RAM, 64 ГБ, arm64, `zygote64_32`).

---

## Что входит в релиз v2.0

### Ядро и загрузка
- `boot/boot-enforcing.img` — ядро 5.15.189 с SukiSU-Nova + SUSFS (SELinux Enforcing, spoofed locked/green). **Рекомендуется.**
- `boot/boot-permissive.img` — то же ядро с SELinux Permissive (для отладки/кривых GSI).
- Ядро пересобрано с безопасными оптимизациями:
  - отключена автоматическая инициализация стека нулями (`-ftrivial-auto-var-init=zero`);
  - `init_on_alloc` по умолчанию отключён;
  - KMI полностью сохранён: CRC экспортируемых символов совпадают с предыдущей сборкой (0 расхождений), вендорные модули (`cfg80211`, `sprd_wlan_combo` и др.) работают;
  - **MGLRU отключён**: в этом 5.15-бэкпорте он вызывает kernel panic в `shrink_lruvec/kfree` под давлением памяти (исправлено в `99-optimize.sh`: `lru_gen=enabled 0`).

### Модули ядра (`modules/`)
- `modules/wifi/` — 35 модулей Wi-Fi (собраны под KMI этого ядра):
  - `ath9k_htc` (AR9271), `carl9170`, `ath/ath9k_hw/ath9k_common`
  - `rt2800usb`, `rt2x00lib/usb`, `rt2800lib` (RT5370/RT3070/RT3572/RT5572 и др.)
  - `mt7601u`, `mt76` (MT7610U, MT7612U/MT7662U)
  - `rtl8xxxu`, `rtl8187`, `zd1211rw`
  - `88XXau` (RTL8812AU/8814AU/8821AU), `8188eu` (RTL8188EUS/ETV), `8821cu` (RTL8811CU/8821CU), `88x2bu` (RTL8812BU/8822BU)
  - `mac80211` (собран с конфигом, совпадающим с вендорным `cfg80211`), `mac80211_hwsim` (тестовый)
  - USB-serial: `usbserial`, `usb_wwan`, `ch341`, `cp210x`, `ftdi_sio`, `pl2303`, `option`, `eeprom_93cx6`
- `modules/usb/` — 16 модулей SDR/Bluetooth:
  - RTL-SDR: `dvb-core`, `dvb_usb_v2`, `dvb-usb-rtl28xxu`, `rtl2830`, `rtl2832`, `rtl2832_sdr`, `i2c-mux`, тюнеры `r820t`, `e4000`, `fc0012`, `fc0013`, `fc2580`, `msi001`
  - Bluetooth USB: `btusb`, `btintel`, `btrtl`
- `modules/susfs4ksu-module.zip`, `modules/realme_note_50_gsi_fix_module_fixed.zip`, `modules/ksu_susfs_tools.zip` — модули/утилиты GSI-фиксов и SUSFS.
- `firmware/` — firmware-overlay для `/vendor/firmware`: Realtek (`rtlwifi`, `rtl_nic`, `rtl_bt`), MediaTek (`mt7601u`, `mt7610u`, `mt7662u` и др.), `htc_9271.fw`, `rt2870.bin`, `zd1211`, `brcm`, `regulatory.db`.

### Скрипты (`scripts/`)
- `scripts/setup.sh` — установка всей сборки на телефон с ПК через ADB (модули, прошивки, скрипты, настройки, приложения, PC-хелпер, опционально прошивка ядра и Kali-тулзы).
- `scripts/setup-kali-tools.sh` — доустановка Kali-пакетов и firmware в существующий Kali chroot `/data/local/nhsystem/kali-arm64`.
- `scripts/service.d/` — автозагрузка:
  - `94-install-compat.sh` — отключение верификатора пакетов, разрешение установки неизвестных приложений, снятие ограничений RuStore;
  - `95-wifi-adapters.sh` — firmware overlay + загрузка Wi-Fi/USB-serial модулей;
  - `96-dev-tools.sh` — увеличенные буферы logd (4 МиБ);
  - `97-usb-tools.sh` — загрузка SDR/Bluetooth модулей;
  - `98-pc-portal.sh` — автозапуск защищённого SSH-портала (только `127.0.0.1`);
  - `99-optimize.sh` — CPU/GPU performance, read_ahead, swappiness 100, MGLRU принудительно выключен, active bucket, анимации 0.5x, 90 Гц, отключение лишних обновлялок.
- `scripts/bin/` — инструменты на телефоне:
  - `adapterctl` — управление внешними USB Wi-Fi адаптерами (status/load/monitor/managed/channel);
  - `badusb` — USB HID-клавиатура (BadUSB) через configfs `/dev/hidg0`;
  - `devstatus` — диагностика устройства (root, SELinux, память, сеть, модули, crash-логи);
  - `oldapp` — установка старых APK с обходом блокировки `targetSdk < 24`, авто-совместимость;
  - `pc-portal` — SSH/SFTP-сервер в Kali chroot (только по ключам, пароли отключены).
- `scripts/pc/phone-ctl` — ПК-хелпер: `setup/connect/shell/sftp/push/pull/status/stop/lan/local/key/app-install/oldapp`.

### Локальный полный бэкап APK (`apps-local/`, не в публичном GitHub)
Для личного восстановления «всего как сейчас» все установленные на телефоне APK
(включая проприетарные и split-APK, ~3.6 ГБ) можно положить в папку `apps-local/`
рядом со `scripts/setup.sh`. Скрипт `setup.sh` автоматически установит все APK из
`apps-local/` (включая split-APK через `adb install-multiple`, с `-g` и обходом
`targetSdk<24`; для старых приложений применит `oldapp compat`).
В публичный репозиторий и релиз проприетарные APK не загружаются по лицензионным
причинам — они есть только в локальном архиве `RMX3834-AOSP15-Full-Local-v2.1.tar.zst`
на ПК, созданном из этого телефона.

### Приложения (`apps/`)
- `OldAppInstaller.apk` — установщик старых APK (`com.rmx3834.oldapp`), перехватывает открытие APK; исходники в `oldapp-src/`.
- `F-Droid.apk`, `PCAPdroid.apk`, `HackersKeyboard.apk` — FOSS-приложения.
- Для Winlator 11.3 (`com.winlator`) используйте отдельный APK из релиза/по ссылке ниже (он большой, ~151 МБ).

### Документация (`docs/`)
- `oldapp.txt`, `wifi-adapters.txt`, `pc-control.txt`, `windows.txt`, `cybertool.txt`, `dev-settings.txt`.

---

## Что НЕ входит в репозиторий (важно)
- **GSI-образ AOSP 15 GApps** (~1.4 ГБ `.img.xz`) — слишком большой для git; скачивается отдельно (ссылка ниже).
- **Kali NetHunter rootfs** (~16 ГБ) — не помещается на GitHub; ставится через NetHunter (`Install Kali`) или официальный `kalifs`, затем `scripts/setup-kali-tools.sh`.
- **Проприетарные APK и GApps** (Google Play/GSM, YouTube, Telegram, DeepSeek, Сбербанк, Ozon, Ozon Банк, Яндекс Музыка, Happ, RuStore, AIDA64, Root Checker, Minecraft и т.п.) — не распространяются по лицензионным причинам. Устанавливаются из RuStore/Google Play/F-Droid. В сборке заранее настроены разрешения на установку и совместимость.
- **Личные данные, ключи SSH, пароли, аккаунты, логи** — не входят в релиз.

---

## Установка с нуля (или обновление)

### 0. Требования
- Разблокированный загрузчик RMX3834 (инструкции: https://github.com/tranducquy0/rmx3834-unlock-kit , https://github.com/TomKing062/CVE-2022-38694_unlock_bootloader). Разблокировка стирает данные.
- ПК с `adb` и `fastboot` (platform-tools).
- Телефон в режиме загрузки/ADB.

### 1. GSI AOSP 15 GApps
Скачайте образ (ponces, arm64 ab, 2025-05-13):
https://github.com/ponces/treble_aosp/releases/download/v2025.05.13/aosp-arm64-ab-gapps-15.0-20250513.img.xz
SHA256 `.img.xz`: `a74775acbb9bc91d7f9ef13c4691865bcc37d9bf249c2538dbeec82a13657fa0`

```bash
xz -d aosp-arm64-ab-gapps-15.0-20250513.img.xz
adb reboot fastboot
fastboot delete-logical-partition product_a
fastboot delete-logical-partition product_b
fastboot flash system aosp-arm64-ab-gapps-15.0-20250513.img
fastboot -w          # ОБНУЛЯЕТ ДАННЫЕ — только при первой установке!
fastboot reboot
```
После первой загрузки AOSP 15 установите SukiSU Nova (и при необходимости модули из `modules/`) и дайте root.

### 2. Ядро
```bash
adb shell 'sync; reboot fastboot'     # fastbootd
fastboot flash boot boot/boot-enforcing.img
fastboot reboot
```
После загрузки: `adb shell su -c id` должен вернуть `uid=0(root)`, ядро `5.15.189-android13-8-g9490e6a669f5-ab167`.

### 3. Установка всей сборки с ПК
Распакуйте релизный архив (или клонируйте репозиторий) и выполните:
```bash
chmod +x scripts/setup.sh
scripts/setup.sh --with-kali --with-winlator
```
Опции:
- `--flash-boot` — сразу прошить `boot/boot-enforcing.img` через fastbootd;
- `--with-kali` — доустановить Kali-пакеты/firmware (нужен уже установленный Kali rootfs в NetHunter);
- `--with-winlator` — установить `apps/Winlator_11.3.apk` (если положить его в `apps/`);
- `--no-apps` — не ставить приложения из `apps/`.

Скрипт сам:
- пушит модули, firmware-overlay, `service.d`-скрипты и утилиты в `/data/adb/`;
- включает настройки разработчика (тапы, координаты, буферы логов, freeform, «не выключать экран» и т.д.);
- отключает верификатор пакетов и разрешает установку неизвестных приложений браузерам/магазинам/файловым менеджерам;
- снимает ограничения RuStore (фон/storage/active bucket);
- устанавливает OldApp Установщик, F-Droid, PCAPdroid, Hacker's Keyboard;
- ставит `phone-ctl` в `~/.local/bin` и поднимает SSH-портал на `127.0.0.1:2222`.

Перезагрузите телефон (`adb reboot`), чтобы применились модули/firmware overlay.

### 4. OldApp Установщик по умолчанию
Один раз откройте любой `.apk` из файлового менеджера/браузера/Telegram → в списке выберите **«OldApp Установщик»** → **«Всегда»**. Дальше все APK (в том числе старые Android 1.x–4.x) будут ставиться автоматически с обходом `targetSdk < 24`.

### 5. Kali (NetHunter)
Установите Kali chroot через приложение NetHunter (`Install Kali`, rootfs `/data/local/nhsystem/kali-arm64`), затем:
```bash
adb push scripts/setup-kali-tools.sh /data/local/tmp/
adb shell 'chmod 755 /data/local/tmp/setup-kali-tools.sh; /data/local/tmp/setup-kali-tools.sh'
```
Будут установлены: hcxtools/hcxdumptool/mdk4/macchanger/airgeddon/tshark/tcpdump/hping3/hashcat/john/crunch/hydra/responder/impacket/smbclient/enum4linux-ng/nikto/gobuster/ffuf/dirb/whatweb/seclists/tor/proxychains4, firmware-realtek/atheros/mediatek/misc, wireless-regdb, rtl-433, rtl-sdr, hackrf, pcscd/pcsc-tools/libnfc/mfoc/mfcuk/proxmark3 и др. (см. `scripts/setup-kali-packages.txt`).

---

## Возможности сборки

### Внешние USB Wi-Fi адаптеры (monitor mode / injection)
Поддержаны: AR9271, CARL9170, RT5370/RT3070/RT3572/RT5572, MT7601U, MT7610U, MT7612U/MT7662U, RTL8188CU/RU/8192CU/8192EU (rtl8xxxu), RTL8187, ZD1211RW, RTL8188EUS/ETV, RTL8812AU/8814AU/8821AU, RTL8811CU/8821CU, RTL8812BU/8822BU.
```sh
adapterctl status
adapterctl monitor wlan1     # перевести внешний адаптер в monitor mode
adapterctl managed wlan1
adapterctl channel wlan1 6
```
Встроенный `wlan0` (sprd_wlan_combo) поддерживает только managed/AP/P2P — для monitor/injection нужен внешний USB-адаптер через OTG. Проверка стека выполнена на `mac80211_hwsim`: захват radiotap/Probe Request работает.

### BadUSB (USB HID-клавиатура)
```sh
badusb enable
badusb type "Hello from RMX3834!"
badusb key enter
badusb key ctrl alt t
badusb key gui r
badusb status
badusb disable
```
Создаёт композитное устройство HID Keyboard + ADB через configfs (`/dev/hidg0`); ADB остаётся доступен.

### SDR / RTL-SDR / HackRF
```sh
rtl_test -t
rtl_433 -f 433.92M -R 0
rtl_fm -f 433.92M -s 200k -r 48k -
hackrf_info
```

### NFC / RFID / смарт-карты (через USB-ридеры ACR122U, PN532, Proxmark3 и т.п.)
```sh
pcscd &
pcsc_scan
nfc-list
mfoc -O card.mfd
proxmark3
```
Встроенного NFC/ИК/Sub-GHz в телефоне нет — только через USB OTG-адаптеры.

### Windows-программы (Winlator 11.3)
1. Скопируйте `.exe` в `/sdcard/Download/` (диск **D:** внутри Wine).
2. Откройте Winlator → контейнер «Контейнер-1» → ▶.
3. Запустите `.exe` из Проводника (диск D:).
Ограничение: Unisoc T612 + Mali-G57; простые Win32-программы работают, тяжёлые 3D-игры могут тормозить. Если программа падает — смените графический драйвер на OpenGL/Gladio (LLVMpipe) и DX Wrapper на WineD3D.


### Kali как часть системы + Linux-десктоп нативно (`kali`)
```sh
kali shell                  # интерактивный shell Kali (chroot)
kali exec nmap -sn 192.168.0.0/24
kali gui start              # XFCE-десктоп в Chrome через noVNC (localhost:6080)
kali app xfce4-terminal     # запустить GUI-программу в десктопе
kali gui stop / status / open
kali mounts                 # проверить /proc,/sys,/sdcard,/storage,dri,usb,tun
```
- `kali gui start` поднимает Xvfb :1 (1280x720), XFCE, x11vnc (только 127.0.0.1:5900)
  и websockify/noVNC (127.0.0.1:6080), затем открывает Chrome с десктопом.
- Внутри Kali доступны нативные ARM64-программы, /sdcard, /storage, сеть/DNS Android,
  /dev/dri, /dev/net/tun, USB-устройства; GUI-программы запускаются через `kali app`.
- Устанавливаются пакеты: xfce4-terminal, x11vnc, xvfb, novnc, websockify,
  dbus-x11, xterm (плюс уже установленный XFCE).
- Подробно: docs/kali.txt. Ограничения: Xvfb программный рендеринг (без GPU 3D),
  звук из Kali-десктопа не проброшен; Kali rootfs в GitHub не входит.

### Защищённый ПК-доступ (SSH/SFTP)
- SSH-портал в Kali chroot на порту 2222.
- По умолчанию слушает **только `127.0.0.1`**; с ПК доступ через USB: `adb forward tcp:2222 tcp:2222`.
- Только ключи ed25519, пароли полностью отключены (`PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `UsePAM no`, `PermitRootLogin prohibit-password`, `MaxAuthTries 3`, `AllowTcpForwarding no`, `PermitTunnel no`).
- LAN-режим только явно: `phone-ctl lan` / `pc-portal start lan` (слушает Wi-Fi IP, только ключи); вернуть USB-режим: `phone-ctl local`.
- Управление ключами: `pc-portal add-key`, `list-keys`, `del-key <N>`, `fingerprint`.
```sh
phone-ctl setup
phone-ctl connect
phone-ctl shell "uname -a"
phone-ctl push file.bin /sdcard/Download/
phone-ctl pull /sdcard/Download/file.bin ./
phone-ctl stop
```

### Старые Android-приложения (вплоть до Android 1.x–4.x)
- Android 15 блокирует `targetSdk < 24`; OldApp Установщик ставит их через `pm install -r -g --bypass-low-target-sdk-block`.
- Автоматически снимает `REVIEW_REQUIRED`, выдаёт runtime-разрешения, включает `LEGACY_STORAGE`/`MANAGE_EXTERNAL_STORAGE`, фоновую работу и whitelist батареи.
- 32-битные приложения работают (`zygote64_32`, `armeabi-v7a`/`armeabi`).
- Проверено: AnyCut (`targetSdk=1`), AsciiCam (`targetSdk=14`, `minSdk=4`), rtl_tcp_andro (`targetSdk=19`, 32-bit), Prestissimo (`targetSdk=17`, 32-bit).
```sh
oldapp install old.apk
oldapp list
oldapp info <package>
oldapp compat <package>
oldapp launch <package>
oldapp uninstall <package>
```


### Универсальный USB на лету (`usbctl`)
`/data/adb/bin/usbctl` переключает USB-режимы без перезагрузки, ADB в кастомных
режимах сохраняется:
```sh
usbctl status
usbctl mode hid                    # ADB + BadUSB HID клавиатура
usbctl mode storage                # ADB + Mass Storage (флешка USBSHARE)
usbctl storage init 2048           # создать/переформатировать FAT32 образ 2 ГБ
usbctl mode ecm                    # ADB + USB ECM сеть (usb0 192.168.42.129/24)
usbctl mode combo hid,storage,ecm  # комбинация функций
usbctl mode mtp|ptp|rndis|ncm|midi # нативный режим Android (+ADB)
usbctl reset                       # вернуть обычный ADB
usbctl host                        # данные USB host/OTG
usbctl type "Hello!"               # печать через HID (после mode hid/combo hid)
```
Проверено на лету: storage → combo hid,storage → combo hid,storage,ecm → native mtp →
reset → combo hid,ecm; ПК видит HID Keyboard, Mass Storage (USBSHARE), CDC ECM.
ACM serial недоступен (ttyGS заняты вендорными sprdgser; их удаление ломает USB).
Подробно: docs/usbctl.txt.

### USB-serial / USB Ethernet / HID / Mass Storage / UVC
- USB-serial: CH340/CH341, CP210x, FTDI, PL2303, generic usbserial, option (3G/4G-модемы).
- USB Ethernet (RTL8152/8153, AX8817x/88179, CDC ECM/NCM), USB HID, Mass Storage, UVC-камеры — встроены в ядро.

---

## Релизные ассеты
В GitHub Release `v2.0` приложены:
- `boot-enforcing.img`, `boot-permissive.img`
- `rmx3834-modules-wifi.tar.xz`, `rmx3834-modules-usb.tar.xz`, `rmx3834-firmware-upper.tar.xz`
- `rmx3834-scripts.tar.xz` (service.d, bin, pc, setup.sh, setup-kali-tools.sh, docs)
- `OldAppInstaller.apk`, `F-Droid.apk`, `PCAPdroid.apk`, `HackersKeyboard.apk`
- `Winlator_11.3.apk` (если загружен; иначе https://github.com/brunodev85/winlator/releases/tag/v11.3.0)
- `RMX3834-AOSP15-Setup-v2.0.tar.xz` — всё вместе для распаковки и запуска `scripts/setup.sh`
- `SHA256SUMS.txt`

## Безопасность и откат
- Перед прошивкой ядра сделайте бэкап текущего boot: `adb shell 'su -c "dd if=/dev/block/by-name/boot_a of=/sdcard/boot-backup.img"'` (или используйте fastboot read-back).
- Старый добрый boot из этой сессии: `boot-before-perf-backup.img` (не входит в релиз, хранится локально).
- В релизе нет ваших ключей, `authorized_keys`, логов и аккаунтов. После установки сгенерируйте новый ключ ПК (`phone-ctl setup`).
- Не включайте `lru_gen` вручную: на этом ядре возможен kernel panic.

## Ссылки
- Исходники ядра/патчи SukiSU/SUSFS: репозиторий SukiSU-Nova, SUSFS4KSU, Android Common Kernel 5.15.
- GSI: https://github.com/ponces/treble_aosp/releases/tag/v2025.05.13
- Winlator: https://github.com/brunodev85/winlator
- NetHunter: https://www.kali.org/docs/nethunter/
