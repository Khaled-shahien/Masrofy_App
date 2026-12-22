package com.khaledshahien.masrofy

import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var uiSounds: UiSoundPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCREEN_PRIVACY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setSecure" -> {
                    val secure = call.argument<Boolean>("secure") ?: false
                    runOnUiThread {
                        if (secure) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            UI_SOUNDS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            val name = call.argument<String>("name")
            val asset = call.argument<String>("asset")
            if (call.method != "play" || name == null || asset == null) {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val player = uiSounds ?: UiSoundPlayer(applicationContext).also { uiSounds = it }
                player.play(name, asset)
                result.success(null)
            } catch (error: Exception) {
                result.error("ui_sound_failed", error.javaClass.simpleName, null)
            }
        }
    }

    override fun onDestroy() {
        uiSounds?.release()
        uiSounds = null
        super.onDestroy()
    }

    private companion object {
        // Keep in sync with MethodChannelScreenPrivacyService.channelName.
        const val SCREEN_PRIVACY_CHANNEL = "masrofy/screen_privacy"

        // Keep in sync with MethodChannelSoundPlayer.channelName.
        const val UI_SOUNDS_CHANNEL = "masrofy/ui_sounds"
    }
}
