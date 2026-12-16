package com.rmx3834.oldapp;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;

public class InstallActivity extends Activity {
    private static final int REQ_PICK = 1001;
    private TextView statusView;
    private Button openButton;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private String installedPackage = null;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        int pad = (int) (18 * getResources().getDisplayMetrics().density);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(pad, pad, pad, pad);
        root.setBackgroundColor(Color.WHITE);

        TextView title = new TextView(this);
        title.setText("OldApp Установщик");
        title.setTextSize(22);
        title.setTextColor(Color.BLACK);
        root.addView(title);

        TextView hint = new TextView(this);
        hint.setText("Устанавливает старые APK (Android 1.x–4.x и новее) через root, с обходом блокировки targetSdk и настройками совместимости.");
        hint.setTextSize(14);
        hint.setTextColor(Color.DKGRAY);
        root.addView(hint);

        Button pickButton = new Button(this);
        pickButton.setText("Выбрать APK");
        pickButton.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                try {
                    Intent i = new Intent(Intent.ACTION_GET_CONTENT);
                    i.addCategory(Intent.CATEGORY_OPENABLE);
                    i.setType("*/*");
                    startActivityForResult(i, REQ_PICK);
                } catch (Exception e) {
                    setStatus("Не удалось открыть выбор файла: " + e);
                }
            }
        });
        root.addView(pickButton);

        openButton = new Button(this);
        openButton.setText("Открыть установленное приложение");
        openButton.setVisibility(View.GONE);
        openButton.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                if (installedPackage != null) launchPackage(installedPackage);
            }
        });
        root.addView(openButton);

        statusView = new TextView(this);
        statusView.setTextSize(14);
        statusView.setTextColor(Color.BLACK);
        statusView.setText("Откройте APK в файловом менеджере/браузере и выберите «OldApp Установщик», либо нажмите «Выбрать APK».");
        root.addView(statusView, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        ScrollView scroll = new ScrollView(this);
        scroll.addView(root);
        setContentView(scroll);

        handleIntent(getIntent());
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        handleIntent(intent);
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == REQ_PICK && resultCode == RESULT_OK && data != null) {
            Uri uri = data.getData();
            if (uri != null) handleUri(uri);
        }
    }

    private void handleIntent(Intent intent) {
        if (intent == null) return;
        String action = intent.getAction();
        Uri uri = null;
        if (Intent.ACTION_VIEW.equals(action)) {
            uri = intent.getData();
        } else if (Intent.ACTION_SEND.equals(action)) {
            uri = intent.getParcelableExtra(Intent.EXTRA_STREAM);
        }
        if (uri != null) handleUri(uri);
    }

    private void setStatus(String text) {
        statusView.setText(text);
    }

    private void uiStatus(final String text) {
        handler.post(new Runnable() {
            public void run() {
                setStatus(text);
            }
        });
    }

    private void handleUri(final Uri uri) {
        uiStatus("Подготовка APK...\n" + uri.toString());
        Thread t = new Thread(new Runnable() {
            public void run() {
                try {
                    String path;
                    if ("file".equals(uri.getScheme())) {
                        path = uri.getPath();
                        if (path == null) throw new Exception("Некорректный путь к файлу");
                    } else {
                        File outFile = new File(getCacheDir(), "install.apk");
                        InputStream in = getContentResolver().openInputStream(uri);
                        if (in == null) throw new Exception("Не удалось открыть файл");
                        OutputStream out = new FileOutputStream(outFile);
                        byte[] buf = new byte[65536];
                        int n;
                        long total = 0;
                        while ((n = in.read(buf)) > 0) {
                            out.write(buf, 0, n);
                            total += n;
                        }
                        out.flush();
                        out.close();
                        in.close();
                        if (total == 0) throw new Exception("Файл пустой");
                        path = outFile.getAbsolutePath();
                    }

                    uiStatus("Установка через root...\nПодтвердите запрос SukiSU, если он появится.\n" + path);
                    String quoted = path.replace("'", "'\\''");
                    String output = runRoot("/data/adb/bin/oldapp install '" + quoted + "'", 240000);
                    String pkg = null;
                    String[] lines = output.split("\n");
                    for (String line : lines) {
                        line = line.trim();
                        if (line.startsWith("package:")) {
                            pkg = line.substring("package:".length()).trim();
                            break;
                        }
                    }
                    installedPackage = pkg;
                    boolean ok = output.contains("Success") && output.contains("Совместимость применена");
                    String msg = (ok ? "Установлено." : "Результат:") + "\n\n" + output;
                    if (!ok && output.contains("Permission denied")) {
                        msg += "\n\nДайте приложению OldApp root-доступ в SukiSU Nova.";
                    }
                    uiStatus(msg);
                    if (pkg != null) {
                        handler.post(new Runnable() {
                            public void run() {
                                openButton.setVisibility(View.VISIBLE);
                                Toast.makeText(InstallActivity.this, "Установлено: " + installedPackage, Toast.LENGTH_LONG).show();
                            }
                        });
                    }
                } catch (Exception e) {
                    uiStatus("Ошибка: " + e.getMessage() + "\n\nПроверьте APK и наличие root-доступа в SukiSU.");
                }
            }
        });
        t.start();
    }

    private String runRoot(String cmd, long timeoutMs) throws Exception {
        ProcessBuilder pb = new ProcessBuilder("su", "-c", cmd);
        pb.redirectErrorStream(true);
        Process p = pb.start();
        StringBuilder sb = new StringBuilder();
        BufferedReader br = new BufferedReader(new InputStreamReader(p.getInputStream()));
        String line;
        while ((line = br.readLine()) != null) {
            sb.append(line).append("\n");
        }
        int rc = p.waitFor();
        sb.append("\n[exit ").append(rc).append("]");
        return sb.toString();
    }

    private void launchPackage(final String pkg) {
        uiStatus("Запуск " + pkg + "...");
        Thread t = new Thread(new Runnable() {
            public void run() {
                try {
                    String quoted = pkg.replace("'", "'\\''");
                    String out = runRoot("/data/adb/bin/oldapp launch '" + quoted + "'", 60000);
                    uiStatus("Запуск:\n" + out);
                } catch (Exception e) {
                    uiStatus("Ошибка запуска: " + e.getMessage());
                }
            }
        });
        t.start();
    }
}
