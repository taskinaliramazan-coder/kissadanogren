package com.kissadanogren.app

import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaPlayer
import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale
import kotlin.math.PI
import kotlin.math.sin
import kotlin.random.Random

class MainActivity : FlutterActivity() {
    private val shareChannelName = "com.kissadanogren/share"
    private val audioChannelName = "com.kissadanogren/audio"
    private val widgetChannelName = "com.kissadanogren/home_widget"

    private var mediaPlayer: MediaPlayer? = null
    private var tts: TextToSpeech? = null
    private var ttsReady: Boolean = false
    private var audioChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // 1) Yerel Metin + Görsel Paylaşım Kanalı
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val subject = call.argument<String>("subject")
                        if (text.isBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                            if (!subject.isNullOrBlank()) {
                                putExtra(Intent.EXTRA_SUBJECT, subject)
                            }
                        }
                        startActivity(Intent.createChooser(intent, subject ?: "Paylaş"))
                        result.success(true)
                    }

                    "shareImage" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName") ?: "kissadan_mesaj.jpg"
                        val text = call.argument<String>("text")
                        val subject = call.argument<String>("subject")
                        if (bytes == null || bytes.isEmpty()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        try {
                            val dir = File(cacheDir, "shared_images").apply { mkdirs() }
                            val file = File(dir, fileName)
                            file.writeBytes(bytes)
                            val uri = FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                file
                            )
                            val mimeType = if (fileName.lowercase(Locale.ROOT).endsWith(".png")) {
                                "image/png"
                            } else {
                                "image/jpeg"
                            }
                            val intent = Intent(Intent.ACTION_SEND).apply {
                                type = mimeType
                                putExtra(Intent.EXTRA_STREAM, uri)
                                if (!text.isNullOrBlank()) {
                                    putExtra(Intent.EXTRA_TEXT, text)
                                }
                                if (!subject.isNullOrBlank()) {
                                    putExtra(Intent.EXTRA_SUBJECT, subject)
                                }
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(Intent.createChooser(intent, subject ?: "Görseli Paylaş"))
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        // 2) Yerel Sesli Kıssa (MP3) + Çevrimdışı Türkçe Bilgi Okuma (TTS) Kanalı
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioChannelName)
        audioChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "playAsset" -> {
                    val assetPath = call.argument<String>("assetPath") ?: ""
                    val ok = playFlutterAsset(assetPath)
                    result.success(ok)
                }

                "playUrl" -> {
                    val url = call.argument<String>("url") ?: ""
                    val ok = playAudioUrl(url)
                    result.success(ok)
                }

                "speakText" -> {
                    val text = call.argument<String>("text") ?: ""
                    speakTurkishText(text)
                    result.success(true)
                }

                "stop" -> {
                    stopAllAudio()
                    result.success(true)
                }

                "pause" -> {
                    val ok = pauseAudio()
                    result.success(ok)
                }

                "resume" -> {
                    val ok = resumeAudio()
                    result.success(ok)
                }

                "setSpeed" -> {
                    val speed = (call.argument<Double>("speed") ?: 1.0).toFloat()
                    val ok = setPlaybackSpeed(speed)
                    result.success(ok)
                }

                "playPaperTear" -> {
                    playSoftPaperTear()
                    result.success(true)
                }

                "playBeadClick" -> {
                    playSoftBeadClick()
                    result.success(true)
                }

                "playSuccessChime" -> {
                    playSoftSuccessChime()
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }

        // 3) Android Ana Ekran Vakit Widget Güncelleme Kanalı
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, widgetChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidget") {
                    val cityName = call.argument<String>("cityName") ?: "İstanbul"
                    val nextPrayerName = call.argument<String>("nextPrayerName") ?: "Sıradaki Vakit"
                    val nextPrayerTime = call.argument<String>("nextPrayerTime") ?: "--:--"
                    val hijriDate = call.argument<String>("hijriDate") ?: "Kıssadan Öğren"
                    PrayerHomeWidgetProvider.saveAndRefresh(
                        this,
                        cityName,
                        nextPrayerName,
                        nextPrayerTime,
                        hijriDate
                    )
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun notifyPlaybackCompleted() {
        runOnUiThread {
            audioChannel?.invokeMethod("onPlaybackCompleted", null)
        }
    }

    private fun stopAllAudio() {
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
        try {
            tts?.stop()
        } catch (_: Exception) {
        }
    }

    private fun playFlutterAsset(assetPath: String): Boolean {
        if (assetPath.isBlank()) return false
        stopAllAudio()
        return try {
            val lookupKey = "flutter_assets/$assetPath"
            val afd = assets.openFd(lookupKey)
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .build()
                )
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                setOnCompletionListener {
                    stopAllAudio()
                    notifyPlaybackCompleted()
                }
                prepare()
                start()
            }
            mediaPlayer = player
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun playAudioUrl(url: String): Boolean {
        if (!url.startsWith("https://")) return false
        stopAllAudio()
        return try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .build()
                )
                setDataSource(url)
                setOnPreparedListener { it.start() }
                setOnCompletionListener {
                    stopAllAudio()
                    notifyPlaybackCompleted()
                }
                setOnErrorListener { _, _, _ ->
                    stopAllAudio()
                    notifyPlaybackCompleted()
                    true
                }
                prepareAsync()
            }
            mediaPlayer = player
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun speakTurkishText(text: String) {
        if (text.isBlank()) return
        stopAllAudio()
        val doSpeak = {
            tts?.language = Locale("tr", "TR")
            tts?.setSpeechRate(0.95f)
            val params = Bundle()
            tts?.speak(text, TextToSpeech.QUEUE_FLUSH, params, "kissadan_tts")
        }
        if (tts != null && ttsReady) {
            doSpeak()
        } else {
            tts = TextToSpeech(this) { status ->
                ttsReady = status == TextToSpeech.SUCCESS
                if (ttsReady) {
                    tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                        override fun onStart(utteranceId: String?) {}
                        override fun onDone(utteranceId: String?) {
                            notifyPlaybackCompleted()
                        }

                        @Deprecated("Deprecated in Java")
                        override fun onError(utteranceId: String?) {
                            notifyPlaybackCompleted()
                        }
                    })
                    doSpeak()
                } else {
                    notifyPlaybackCompleted()
                }
            }
        }
    }

    private fun playSoftPaperTear() {
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager != null && audioManager.ringerMode != AudioManager.RINGER_MODE_NORMAL) {
                return
            }
            Thread {
                try {
                    val sampleRate = 22050
                    val durationMs = 210
                    val numSamples = (sampleRate * durationMs) / 1000
                    val pcm = ShortArray(numSamples)
                    var prev = 0.0
                    val rng = Random(System.nanoTime())
                    for (i in 0 until numSamples) {
                        val t = i.toDouble() / numSamples
                        val env = sin(PI * t) * (1.0 - 0.35 * t)
                        val white = rng.nextDouble(-1.0, 1.0)
                        // Yumuşak yüksek geçişli kağıt hışırtısı
                        val crisp = (white - 0.55 * prev)
                        prev = white
                        val sample = (crisp * env * 4200.0).toInt().coerceIn(-32767, 32767)
                        pcm[i] = sample.toShort()
                    }
                    val track = AudioTrack.Builder()
                        .setAudioAttributes(
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build()
                        )
                        .setAudioFormat(
                            AudioFormat.Builder()
                                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                                .setSampleRate(sampleRate)
                                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                                .build()
                        )
                        .setBufferSizeInBytes(pcm.size * 2)
                        .setTransferMode(AudioTrack.MODE_STATIC)
                        .build()
                    track.write(pcm, 0, pcm.size)
                    track.play()
                    Thread.sleep(durationMs.toLong() + 40L)
                    track.stop()
                    track.release()
                } catch (_: Exception) {
                }
            }.start()
        } catch (_: Exception) {
        }
    }

    private fun pauseAudio(): Boolean {
        return try {
            val p = mediaPlayer
            if (p != null && p.isPlaying) {
                p.pause()
                true
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun resumeAudio(): Boolean {
        return try {
            val p = mediaPlayer
            if (p != null && !p.isPlaying) {
                p.start()
                true
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun setPlaybackSpeed(speed: Float): Boolean {
        val safeSpeed = speed.coerceIn(0.75f, 1.5f)
        return try {
            tts?.setSpeechRate(safeSpeed)
            val p = mediaPlayer
            if (p != null && android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
                p.playbackParams = p.playbackParams.setSpeed(safeSpeed)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun playSoftBeadClick() {
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager != null && audioManager.ringerMode != AudioManager.RINGER_MODE_NORMAL) {
                return
            }
            Thread {
                try {
                    val sampleRate = 22050
                    val durationMs = 34
                    val numSamples = (sampleRate * durationMs) / 1000
                    val pcm = ShortArray(numSamples)
                    for (i in 0 until numSamples) {
                        val t = i.toDouble() / sampleRate
                        val env = kotlin.math.exp(-t * 140.0)
                        val tone = sin(2.0 * PI * 980.0 * t) * 0.65 +
                            sin(2.0 * PI * 2140.0 * t) * 0.35
                        val sample = (tone * env * 12000.0).toInt().coerceIn(-32767, 32767)
                        pcm[i] = sample.toShort()
                    }
                    val track = AudioTrack.Builder()
                        .setAudioAttributes(
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build()
                        )
                        .setAudioFormat(
                            AudioFormat.Builder()
                                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                                .setSampleRate(sampleRate)
                                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                                .build()
                        )
                        .setBufferSizeInBytes(pcm.size * 2)
                        .setTransferMode(AudioTrack.MODE_STATIC)
                        .build()
                    track.write(pcm, 0, pcm.size)
                    track.play()
                    Thread.sleep(durationMs.toLong() + 20L)
                    track.stop()
                    track.release()
                } catch (_: Exception) {
                }
            }.start()
        } catch (_: Exception) {
        }
    }

    private fun playSoftSuccessChime() {
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager != null && audioManager.ringerMode != AudioManager.RINGER_MODE_NORMAL) {
                return
            }
            Thread {
                try {
                    val sampleRate = 22050
                    val durationMs = 260
                    val numSamples = (sampleRate * durationMs) / 1000
                    val pcm = ShortArray(numSamples)
                    for (i in 0 until numSamples) {
                        val t = i.toDouble() / sampleRate
                        val env1 = kotlin.math.exp(-t * 15.0)
                        val tone1 = sin(2.0 * PI * 587.33 * t) * 0.55 +
                            sin(2.0 * PI * 880.0 * t) * 0.25
                        var sampleVal = tone1 * env1
                        if (t > 0.085) {
                            val t2 = t - 0.085
                            val env2 = kotlin.math.exp(-t2 * 14.0)
                            val tone2 = sin(2.0 * PI * 783.99 * t2) * 0.55 +
                                sin(2.0 * PI * 1174.66 * t2) * 0.20
                            sampleVal += tone2 * env2
                        }
                        val sample = (sampleVal * 9500.0).toInt().coerceIn(-32767, 32767)
                        pcm[i] = sample.toShort()
                    }
                    val track = AudioTrack.Builder()
                        .setAudioAttributes(
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build()
                        )
                        .setAudioFormat(
                            AudioFormat.Builder()
                                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                                .setSampleRate(sampleRate)
                                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                                .build()
                        )
                        .setBufferSizeInBytes(pcm.size * 2)
                        .setTransferMode(AudioTrack.MODE_STATIC)
                        .build()
                    track.write(pcm, 0, pcm.size)
                    track.play()
                    Thread.sleep(durationMs.toLong() + 30L)
                    track.stop()
                    track.release()
                } catch (_: Exception) {
                }
            }.start()
        } catch (_: Exception) {
        }
    }

    override fun onDestroy() {
        stopAllAudio()
        tts?.shutdown()
        tts = null
        super.onDestroy()
    }
}
