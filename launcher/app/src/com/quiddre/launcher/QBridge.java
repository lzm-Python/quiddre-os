package com.quiddre.launcher;

import android.webkit.JavascriptInterface;

/**
 * 页面与系统之间的桥。刻意写成独立顶层类：d8 8.2 在处理"内部类 + 隐式外部引用"
 * 时会内部报错，拆成顶层类后可以正常过 dex。
 */
final class QBridge {

    private final MainActivity host;

    QBridge(MainActivity host) {
        this.host = host;
    }

    @JavascriptInterface
    public void speak(String text) {
        host.speak(text);
    }

    @JavascriptInterface
    public void stopSpeak() {
        host.stopSpeak();
    }

    @JavascriptInterface
    public void toast(String msg) {
        host.toast(msg);
    }

    @JavascriptInterface
    public String platform() {
        return "android";
    }

    /** 页面在桌面层（没有浮层可关）时回这一句，把任务沉到后台 */
    @JavascriptInterface
    public void exitIfHome() {
        host.toBack();
    }
}
