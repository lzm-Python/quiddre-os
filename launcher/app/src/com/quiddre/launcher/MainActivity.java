package com.quiddre.launcher;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.graphics.Color;
import android.graphics.drawable.ColorDrawable;
import android.os.Build;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;
import android.view.KeyEvent;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

import java.util.Locale;

/**
 * Quiddre Mobile OS · 表面层宿主
 *
 * 只做一件事：把 assets/index.html 这张自绘表面层铺满整块屏幕，
 * 并把系统能力（返回键、语音）桥接给页面。
 * 原生侧不画任何一个像素，换界面不用重新打包。
 *
 * 注意：这里刻意不用任何内部类/匿名类。d8 8.2.2 在遇到"内部类 + 隐式外部引用"时
 * 会在写 dex 阶段抛 NPE，所有回调都拆成了同包的顶层类（QBridge / QTts）。
 */
public class MainActivity extends Activity {

    private WebView web;
    private TextToSpeech tts;
    private boolean ttsReady = false;

    @SuppressLint({"SetJavaScriptEnabled", "AddJavascriptInterface"})
    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);

        requestWindowFeature(Window.FEATURE_NO_TITLE);
        getWindow().setFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN,
                WindowManager.LayoutParams.FLAG_FULLSCREEN);
        getWindow().setBackgroundDrawable(new ColorDrawable(Color.BLACK));

        WebView v = new WebView(this);
        v.setBackgroundColor(Color.BLACK);
        v.setOverScrollMode(View.OVER_SCROLL_NEVER);

        WebSettings s = v.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setAllowFileAccess(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setSupportZoom(false);
        s.setBuiltInZoomControls(false);
        s.setDisplayZoomControls(false);
        s.setUseWideViewPort(true);
        s.setLoadWithOverviewMode(true);
        s.setCacheMode(WebSettings.LOAD_NO_CACHE);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            s.setMixedContentMode(WebSettings.MIXED_CONTENT_ALWAYS_ALLOW);
        }

        v.setWebViewClient(new WebViewClient());
        v.setWebChromeClient(new WebChromeClient());
        v.addJavascriptInterface(new QBridge(this), "QNative");
        v.loadUrl("file:///android_asset/index.html");

        web = v;
        setContentView(v);

        tts = new TextToSpeech(this, new QTts(this));
        immersive();
    }

    /* ---------- 给桥用的包级方法 ---------- */

    void speak(String text) {
        if (tts == null || !ttsReady || text == null) return;
        tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, "q");
    }

    void stopSpeak() {
        if (tts != null) tts.stop();
    }

    void toast(String msg) {
        Toast.makeText(this, msg, Toast.LENGTH_SHORT).show();
    }

    void toBack() {
        moveTaskToBack(true);
    }

    void onTtsReady(int status) {
        if (status != TextToSpeech.SUCCESS || tts == null) return;
        int r = tts.setLanguage(Locale.SIMPLIFIED_CHINESE);
        if (r == TextToSpeech.LANG_MISSING_DATA || r == TextToSpeech.LANG_NOT_SUPPORTED) {
            tts.setLanguage(Locale.CHINA);
        }
        tts.setSpeechRate(0.92f);
        ttsReady = true;
    }

    /* ---------- 窗口 / 生命周期 ---------- */

    private void immersive() {
        View d = getWindow().getDecorView();
        d.setSystemUiVisibility(
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                        | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
    }

    /**
     * 返回键先交给页面收一层。
     * 页面自己判断有没有浮层：有关掉最上面的，没有就回调 exitIfHome 把任务沉到后台。
     * 不用 ValueCallback —— d8 8.2.2 处理它的实现类会崩。
     */
    @Override
    public boolean onKeyDown(int code, KeyEvent e) {
        if (code == KeyEvent.KEYCODE_BACK && web != null) {
            web.evaluateJavascript(
                    "(function(){try{"
                            + "if(typeof anyLayerOpen==='function'&&anyLayerOpen()){goBack();return;}"
                            + "if(window.QNative&&QNative.exitIfHome)QNative.exitIfHome();"
                            + "}catch(x){}})()", null);
            return true;
        }
        return super.onKeyDown(code, e);
    }

    @Override
    public void onWindowFocusChanged(boolean has) {
        super.onWindowFocusChanged(has);
        if (has) immersive();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (web != null) web.onResume();
        immersive();
    }

    @Override
    protected void onPause() {
        super.onPause();
        if (web != null) web.onPause();
    }

    @Override
    protected void onDestroy() {
        if (tts != null) {
            tts.stop();
            tts.shutdown();
            tts = null;
        }
        if (web != null) {
            web.loadUrl("about:blank");
            web.destroy();
            web = null;
        }
        super.onDestroy();
    }
}
