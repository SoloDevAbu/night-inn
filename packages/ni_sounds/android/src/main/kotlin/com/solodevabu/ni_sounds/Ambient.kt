package com.solodevabu.ni_sounds

import android.annotation.SuppressLint
import android.content.Context
import android.os.SystemClock
import kotlinx.coroutines.MainScope

/** The one player of this process, shared by the service and every Flutter engine. */
internal object Ambient {
    // Holds the application context, which lives as long as the process.
    @SuppressLint("StaticFieldLeak")
    private var controller: AmbientController? = null

    /** Call on the main thread. */
    fun controller(context: Context): AmbientController =
        controller ?: context.applicationContext.let { app ->
            AmbientController(
                scope = MainScope(),
                loops = LoopSource(app),
                phone = AndroidPhone(app),
                clock =
                    object : AmbientClock {
                        override fun elapsedMs() = SystemClock.elapsedRealtime()

                        override fun wallMs() = System.currentTimeMillis()
                    },
            ).also { controller = it }
        }
}
