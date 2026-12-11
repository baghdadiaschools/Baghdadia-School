package iq.baghdadia.baghdadia

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var sounds: SoundPool? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val pool = SoundPool.Builder().setMaxStreams(1).setAudioAttributes(
            AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build()
        sounds = pool
        val ids = mutableMapOf<String, Int>()
        for (id in "tap feature open close scan login success sent receive error".split(" ")) {
            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset("assets/$id.wav")
            runCatching { assets.openFd(key).use { ids[id] = pool.load(it, 1) } }
        }
        val manager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "school/sound").setMethodCallHandler { call, result ->
            if (call.method == "reduceTransparency") {
                // Some Android vendors expose a system setting for this preference.
                val reduced = runCatching {
                    android.provider.Settings.System.getInt(contentResolver, "reduce_transparency", 0) != 0 ||
                    android.provider.Settings.Secure.getInt(contentResolver, "reduce_transparency", 0) != 0
                }.getOrDefault(true)
                result.success(reduced)
                return@setMethodCallHandler
            }
            if (call.method == "play" && manager.ringerMode == AudioManager.RINGER_MODE_NORMAL &&
                manager.mode == AudioManager.MODE_NORMAL && !manager.isMusicActive && hasWindowFocus()) {
                val vol = (call.argument<Double>("volume") ?: 0.35).toFloat().coerceIn(0f, 1f)
                ids[call.argument<String>("id") ?: ""]?.let { pool.play(it,vol,vol,1,0,1f) }
            }
            result.success(null)
        }
    }
    override fun onDestroy() {
        sounds?.release()
        super.onDestroy()
    }
}
