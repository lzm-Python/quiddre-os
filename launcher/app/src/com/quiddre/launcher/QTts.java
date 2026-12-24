package com.quiddre.launcher;

import android.speech.tts.TextToSpeech;

/** 语音引擎初始化回调，理由同 QBridge：拆成顶层类。 */
final class QTts implements TextToSpeech.OnInitListener {

    private final MainActivity host;

    QTts(MainActivity host) {
        this.host = host;
    }

    @Override
    public void onInit(int status) {
        host.onTtsReady(status);
    }
}
