package com.kissadanogren.app

import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaPlayer
import android.media.SoundPool
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random

class MainActivity : FlutterActivity() {
    private val shareChannelName = "com.kissadanogren/share"
    private val audioChannelName = "com.kissadanogren/audio"
    private val narrationChannelName = "com.kissadanogren/narration_audio"
    private val widgetChannelName = "com.kissadanogren/home_widget"
    private val deepLinkChannelName = "com.kissadanogren/deep_link"

    private var mediaPlayer: MediaPlayer? = null
    private var narrationPlayer: MediaPlayer? = null
    private var narrationSpeed: Float = 1.0f
    private var audioChannel: MethodChannel? = null
    private var narrationChannel: MethodChannel? = null
    private var deepLinkChannel: MethodChannel? = null
    private var pendingDeepLinkUri: String? = null
    private var soundPool: SoundPool? = null
    private val loadedSoundIds = mutableMapOf<String, Int>()
    private val pendingPlayIds = mutableSetOf<Int>()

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

        // 2) Yerel Sesli Tilavet / Namaz (MP3) + Akustik SFX Kanalı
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

                "playWrongTone" -> {
                    playSoftWrongTone()
                    result.success(true)
                }

                "playShortAsset" -> {
                    val assetPath = call.argument<String>("assetPath") ?: ""
                    val ok = playShortFlutterAsset(assetPath)
                    result.success(ok)
                }

                else -> result.notImplemented()
            }
        }

        // 2b) Kişisel Sesli Anlatım (.ogg yerel önbellek) Oynatıcı Kanalı
        val narrChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, narrationChannelName)
        narrationChannel = narrChannel
        narrChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "playFile" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val speed = (call.argument<Double>("speed") ?: 1.0).toFloat()
                    val durationMs = playNarrationFile(filePath, speed)
                    result.success(durationMs)
                }

                "pause" -> {
                    result.success(pauseNarrationAudio())
                }

                "resume" -> {
                    result.success(resumeNarrationAudio())
                }

                "seekTo" -> {
                    val positionMs = call.argument<Int>("positionMs") ?: 0
                    result.success(seekNarrationAudio(positionMs))
                }

                "setSpeed" -> {
                    val speed = (call.argument<Double>("speed") ?: 1.0).toFloat()
                    result.success(setNarrationSpeed(speed))
                }

                "stop" -> {
                    stopNarrationAudio()
                    result.success(true)
                }

                "getPlaybackState" -> {
                    result.success(getNarrationPlaybackState())
                }

                else -> result.notImplemented()
            }
        }

        // 3) Android 4'lü Ana Ekran Widget Paketi & Widget Stüdyosu Kanalı
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, widgetChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidget" -> {
                        val cityName = call.argument<String>("cityName") ?: "İstanbul"
                        val nextPrayerName = call.argument<String>("nextPrayerName") ?: "Sıradaki Vakit"
                        val nextPrayerTime = call.argument<String>("nextPrayerTime") ?: "--:--"
                        val hijriDate = call.argument<String>("hijriDate") ?: "Kıssadan Öğren"
                        PrayerHomeWidgetProvider.saveAndRefresh(
                            this,
                            cityName,
                            nextPrayerName,
                            nextPrayerTime,
                            hijriDate,
                        )
                        result.success(true)
                    }

                    "syncPrayerWidget" -> {
                        val cityName = call.argument<String>("cityName") ?: "İstanbul"
                        val nextPrayerName = call.argument<String>("nextPrayerName") ?: "Sıradaki Vakit"
                        val nextPrayerTime = call.argument<String>("nextPrayerTime") ?: "--:--"
                        val hijriDate = call.argument<String>("hijriDate") ?: "Kıssadan Öğren"
                        val nextPrayerEpochMs = (call.argument<Number>("nextPrayerEpochMs")?.toLong()) ?: 0L
                        val currentPrayerKey = call.argument<String>("currentPrayerKey") ?: ""
                        WidgetDataStore.savePrayerPayload(
                            context = this,
                            cityName = cityName,
                            nextPrayerName = nextPrayerName,
                            nextPrayerTime = nextPrayerTime,
                            hijriDate = hijriDate,
                            nextPrayerEpochMs = nextPrayerEpochMs,
                            currentPrayerKey = currentPrayerKey,
                            fajr = call.argument<String>("fajr") ?: "--:--",
                            sunrise = call.argument<String>("sunrise") ?: "--:--",
                            dhuhr = call.argument<String>("dhuhr") ?: "--:--",
                            asr = call.argument<String>("asr") ?: "--:--",
                            maghrib = call.argument<String>("maghrib") ?: "--:--",
                            isha = call.argument<String>("isha") ?: "--:--",
                            countdownLabel = call.argument<String>("countdownLabel") ?: "Kalan",
                            quranLabel = call.argument<String>("quranLabel") ?: "Kur’an",
                            tasbihLabel = call.argument<String>("tasbihLabel") ?: "Tesbih",
                        )
                        PrayerHomeWidgetProvider.refreshAll(this)
                        PrayerStripWidgetProvider.refreshAll(this)
                        result.success(true)
                    }

                    "syncEditorialWidget" -> {
                        WidgetDataStore.saveEditorialPayload(
                            context = this,
                            hisseTitle = call.argument<String>("hisseTitle") ?: "Günün Hissesi",
                            hisseBody = call.argument<String>("hisseBody") ?: "",
                            hisseSource = call.argument<String>("hisseSource") ?: "",
                            ayetTitle = call.argument<String>("ayetTitle") ?: "Günün Ayeti",
                            ayetBody = call.argument<String>("ayetBody") ?: "",
                            ayetSource = call.argument<String>("ayetSource") ?: "",
                            hadisTitle = call.argument<String>("hadisTitle") ?: "Günün Hadisi",
                            hadisBody = call.argument<String>("hadisBody") ?: "",
                            hadisSource = call.argument<String>("hadisSource") ?: "",
                            cycleLabel = call.argument<String>("cycleLabel") ?: "Değiştir ↻",
                        )
                        EditorialDailyWidgetProvider.refreshAll(this)
                        result.success(true)
                    }

                    "syncTasbihWidget" -> {
                        WidgetDataStore.saveTasbihAndGardenPayload(
                            context = this,
                            tasbihTitle = call.argument<String>("tasbihTitle") ?: "Sübhanallah",
                            tasbihCount = call.argument<Int>("tasbihCount") ?: 0,
                            tasbihTarget = call.argument<Int>("tasbihTarget") ?: 33,
                            gardenSummary = call.argument<String>("gardenSummary") ?: "İyilik Bahçem",
                            tapHint = call.argument<String>("tapHint") ?: "+1 Dokun",
                        )
                        QuickTasbihWidgetProvider.refreshAll(this)
                        result.success(true)
                    }

                    "applyWidgetStyle" -> {
                        WidgetDataStore.saveStyle(
                            context = this,
                            themeId = call.argument<String>("themeId") ?: "sage",
                            opacityPercent = call.argument<Int>("opacityPercent") ?: 96,
                            radiusMode = call.argument<String>("radiusMode") ?: "balanced",
                            showHijri = call.argument<Boolean>("showHijri") ?: true,
                        )
                        WidgetDataStore.refreshAllWidgets(this)
                        result.success(true)
                    }

                    "readWidgetStyle" -> {
                        val p = WidgetDataStore.prefs(this)
                        result.success(
                            mapOf(
                                "themeId" to (p.getString("styleTheme", "sage") ?: "sage"),
                                "opacityPercent" to p.getInt("styleOpacity", 96),
                                "radiusMode" to (p.getString("styleRadius", "balanced") ?: "balanced"),
                                "showHijri" to p.getBoolean("styleShowHijri", true),
                            )
                        )
                    }

                    "consumePendingTasbihDelta" -> {
                        result.success(WidgetDataStore.consumePendingTasbihDelta(this))
                    }

                    "requestPinWidget" -> {
                        val kind = call.argument<String>("widgetKind") ?: "prayer"
                        result.success(WidgetDataStore.requestPinWidget(this, kind))
                    }

                    "refreshAllWidgets" -> {
                        WidgetDataStore.refreshAllWidgets(this)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        // 4) Cold-Start & Warm-Start Deep Link Kanalı (kissadanogren://...)
        extractDeepLinkFromIntent(intent)?.let { uri ->
            pendingDeepLinkUri = uri
        }
        val dlChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, deepLinkChannelName)
        deepLinkChannel = dlChannel
        dlChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialLink" -> {
                    val uri = pendingDeepLinkUri
                    pendingDeepLinkUri = null
                    result.success(uri)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val uri = extractDeepLinkFromIntent(intent) ?: return
        val channel = deepLinkChannel
        if (channel != null) {
            runOnUiThread {
                channel.invokeMethod("onDeepLink", uri)
            }
        } else {
            pendingDeepLinkUri = uri
        }
    }

    private fun extractDeepLinkFromIntent(intent: Intent?): String? {
        val data = intent?.data ?: return null
        if (data.scheme.equals("kissadanogren", ignoreCase = true)) {
            return data.toString()
        }
        return null
    }

    private fun notifyPlaybackCompleted() {
        runOnUiThread {
            audioChannel?.invokeMethod("onPlaybackCompleted", null)
        }
    }

    private fun notifyNarrationCompleted() {
        runOnUiThread {
            narrationChannel?.invokeMethod("onNarrationCompleted", null)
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
    }

    private fun stopNarrationAudio() {
        try {
            narrationPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            narrationPlayer?.release()
        } catch (_: Exception) {
        }
        narrationPlayer = null
    }

    private fun playFlutterAsset(assetPath: String): Boolean {
        if (assetPath.isBlank()) return false
        stopAllAudio()
        stopNarrationAudio()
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
        stopNarrationAudio()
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

    private fun playNarrationFile(filePath: String, speed: Float): Int {
        if (filePath.isBlank()) return -1
        val file = File(filePath)
        if (!file.exists() || !file.isFile || file.length() <= 0L) return -1
        stopAllAudio()
        stopNarrationAudio()
        narrationSpeed = speed.coerceIn(0.75f, 1.5f)
        return try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .build()
                )
                setDataSource(file.absolutePath)
                setOnCompletionListener {
                    stopNarrationAudio()
                    notifyNarrationCompleted()
                }
                setOnErrorListener { _, _, _ ->
                    stopNarrationAudio()
                    notifyNarrationCompleted()
                    true
                }
                prepare()
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
                    playbackParams = playbackParams.setSpeed(narrationSpeed)
                }
                start()
            }
            narrationPlayer = player
            player.duration.coerceAtLeast(0)
        } catch (_: Exception) {
            stopNarrationAudio()
            -1
        }
    }

    private fun pauseNarrationAudio(): Boolean {
        return try {
            val p = narrationPlayer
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

    private fun resumeNarrationAudio(): Boolean {
        return try {
            val p = narrationPlayer
            if (p != null && !p.isPlaying) {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
                    p.playbackParams = p.playbackParams.setSpeed(narrationSpeed)
                }
                p.start()
                true
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun seekNarrationAudio(positionMs: Int): Boolean {
        return try {
            val p = narrationPlayer ?: return false
            val duration = p.duration.coerceAtLeast(0)
            val target = positionMs.coerceIn(0, duration)
            p.seekTo(target)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun setNarrationSpeed(speed: Float): Boolean {
        narrationSpeed = speed.coerceIn(0.75f, 1.5f)
        return try {
            val p = narrationPlayer
            if (p != null && android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
                val wasPlaying = p.isPlaying
                p.playbackParams = p.playbackParams.setSpeed(narrationSpeed)
                if (!wasPlaying && p.isPlaying) {
                    p.pause()
                }
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun getNarrationPlaybackState(): Map<String, Any> {
        val p = narrationPlayer
        if (p == null) {
            return mapOf(
                "positionMs" to 0,
                "durationMs" to 0,
                "isPlaying" to false
            )
        }
        return try {
            mapOf(
                "positionMs" to p.currentPosition.coerceAtLeast(0),
                "durationMs" to p.duration.coerceAtLeast(0),
                "isPlaying" to p.isPlaying
            )
        } catch (_: Exception) {
            mapOf(
                "positionMs" to 0,
                "durationMs" to 0,
                "isPlaying" to false
            )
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

    /** Yanlış cevap / uyarı için yumuşak, alçak tonlu ahşap/marimba ikili vuruş (asla cızırtılı değil). */
    private fun playSoftWrongTone() {
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager != null && audioManager.ringerMode != AudioManager.RINGER_MODE_NORMAL) {
                return
            }
            Thread {
                try {
                    val sampleRate = 22050
                    val durationMs = 300
                    val numSamples = (sampleRate * durationMs) / 1000
                    val pcm = ShortArray(numSamples)
                    for (i in 0 until numSamples) {
                        val t = i.toDouble() / sampleRate
                        var sampleVal = 0.0
                        // 1. vuruş: F3 (174 Hz) yumuşak alçak ahşap darbe
                        val env1 = exp(-t * 16.0) * minOf(1.0, t / 0.006)
                        val f1 = 174.6 - 18.0 * minOf(1.0, t / 0.10)
                        sampleVal += (sin(2.0 * PI * f1 * t) * 0.85 +
                            sin(2.0 * PI * f1 * 2.0 * t) * 0.15) * env1
                        // 2. vuruş: C3 (130 Hz) sakin kararlı bitiş
                        val t2 = t - 0.12
                        if (t2 > 0.0) {
                            val env2 = exp(-t2 * 13.0) * minOf(1.0, t2 / 0.006)
                            val f2 = 130.8 - 12.0 * minOf(1.0, t2 / 0.12)
                            sampleVal += (sin(2.0 * PI * f2 * t2) * 0.90 +
                                sin(2.0 * PI * f2 * 2.0 * t2) * 0.12) * env2
                        }
                        val sample = (sampleVal * 10500.0).toInt().coerceIn(-32767, 32767)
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

    private fun ensureSoundPool(): SoundPool {
        soundPool?.let { return it }
        val pool = SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
        pool.setOnLoadCompleteListener { sp, sampleId, status ->
            if (status == 0 && pendingPlayIds.remove(sampleId)) {
                sp.play(sampleId, 0.92f, 0.92f, 1, 0, 1.0f)
            }
        }
        soundPool = pool
        return pool
    }

    private fun playShortFlutterAsset(assetPath: String): Boolean {
        if (assetPath.isBlank()) return false
        return try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager != null && audioManager.ringerMode != AudioManager.RINGER_MODE_NORMAL) {
                return false
            }
            val pool = ensureSoundPool()
            val cachedId = loadedSoundIds[assetPath]
            if (cachedId != null) {
                pool.play(cachedId, 0.92f, 0.92f, 1, 0, 1.0f)
                return true
            }
            val lookupKey = "flutter_assets/$assetPath"
            val afd = assets.openFd(lookupKey)
            val id = pool.load(afd, 1)
            afd.close()
            loadedSoundIds[assetPath] = id
            pendingPlayIds.add(id)
            true
        } catch (_: Exception) {
            false
        }
    }

    override fun onDestroy() {
        stopAllAudio()
        stopNarrationAudio()
        soundPool?.release()
        soundPool = null
        loadedSoundIds.clear()
        pendingPlayIds.clear()
        super.onDestroy()
    }
}
