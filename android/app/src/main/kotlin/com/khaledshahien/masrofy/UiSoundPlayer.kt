package com.khaledshahien.masrofy

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.FlutterInjector

/**
 * Plays short interface sounds from Flutter assets.
 *
 * USAGE_ASSISTANCE_SONIFICATION makes them follow the system sound volume and
 * silent mode. Audio focus is never requested, so music and calls continue.
 */
class UiSoundPlayer(private val context: Context) {
    private val loadedIds = mutableSetOf<Int>()
    private val idsByName = mutableMapOf<String, Int>()
    private val pool: SoundPool =
        SoundPool.Builder()
            .setMaxStreams(2)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            .build()

    init {
        pool.setOnLoadCompleteListener { _, id, status ->
            // The first request for a sound loads it, then plays it here.
            if (status == 0) {
                loadedIds.add(id)
                start(id)
            }
        }
    }

    /** Throws when [asset] is missing; Dart logs it and carries on. */
    fun play(name: String, asset: String) {
        val id = idsByName[name]
        if (id == null) {
            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
            context.assets.openFd(key).use { idsByName[name] = pool.load(it, 1) }
        } else if (id in loadedIds) {
            start(id)
        }
    }

    fun release() = pool.release()

    private fun start(id: Int) {
        pool.play(id, 1f, 1f, 1, 0, 1f)
    }
}
