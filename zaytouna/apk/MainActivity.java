package com.dhikra.montage;

import android.app.DownloadManager;
import android.content.ContentValues;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.provider.MediaStore;
import android.util.Base64;
import android.webkit.CookieManager;
import android.webkit.JavascriptInterface;
import android.webkit.URLUtil;
import android.webkit.WebView;
import android.widget.Toast;
import com.getcapacitor.BridgeActivity;
import java.io.File;
import java.io.FileOutputStream;
import java.io.OutputStream;

public class MainActivity extends BridgeActivity {
  class Saver {
    @JavascriptInterface
    public void openExternal(String url) {
      try {
        android.content.Intent i = new android.content.Intent(android.content.Intent.ACTION_VIEW, Uri.parse(url));
        i.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK);
        startActivity(i);
      } catch (Exception e) {
        runOnUiThread(() -> Toast.makeText(MainActivity.this, "تعذّر فتح المتصفح", Toast.LENGTH_LONG).show());
      }
    }
    @JavascriptInterface
    public void save(String b64, String mime, String name) {
      try {
        byte[] data = Base64.decode(b64, Base64.DEFAULT);
        if (Build.VERSION.SDK_INT >= 29) {
          ContentValues v = new ContentValues();
          v.put(MediaStore.Downloads.DISPLAY_NAME, name);
          v.put(MediaStore.Downloads.MIME_TYPE, mime);
          v.put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS);
          Uri u = getContentResolver().insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, v);
          OutputStream o = getContentResolver().openOutputStream(u);
          o.write(data); o.close();
        } else {
          File f = new File(getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS), name);
          FileOutputStream o = new FileOutputStream(f); o.write(data); o.close();
        }
        runOnUiThread(() -> Toast.makeText(MainActivity.this, "تم الحفظ في التنزيلات: " + name, Toast.LENGTH_LONG).show());
      } catch (Exception e) {
        runOnUiThread(() -> Toast.makeText(MainActivity.this, "تعذّر الحفظ: " + e.getMessage(), Toast.LENGTH_LONG).show());
      }
    }
  }

  @Override
  public void onCreate(Bundle b) {
    super.onCreate(b);
    final WebView w = getBridge().getWebView();
    w.addJavascriptInterface(new Saver(), "DkSaver");
    w.setDownloadListener((url, ua, cd, mime, len) -> {
      String name = URLUtil.guessFileName(url, cd, mime);
      if (url.startsWith("blob:")) {
        String js = "fetch('" + url + "').then(r=>r.blob()).then(b=>{var f=new FileReader();f.onloadend=function(){DkSaver.save(f.result.split(',')[1],'" + (mime == null || mime.isEmpty() ? "video/webm" : mime) + "','" + (name.contains(".") ? name : name + ".webm") + "')};f.readAsDataURL(b)})";
        runOnUiThread(() -> w.evaluateJavascript(js, null));
      } else {
        new Saver().openExternal(url);
      }
    });
  }
}
