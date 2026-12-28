package com.solodevabu.ni_alarm

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.UserManager
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextClock
import android.widget.TextView
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * The ringing alarm over the lock screen. It works without Flutter, which takes too long to start
 * and is not available before the first unlock.
 */
internal class RingActivity : Activity() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val handler = Handler(Looper.getMainLooper())
    private val rise = Runnable { showDawn() }
    private lateinit var center: AlarmCenter
    private lateinit var dawn: DawnView
    private lateinit var title: TextView
    private lateinit var stop: Button
    private lateinit var snooze: Button

    /** Set once the user has stopped the alarm, until the app has taken over. */
    private var isLeaving = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        center = AlarmCenter.of(this)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        setContentView(createViews())
        if (intent.action == ACTION_STOP) stopAndOpenApp()
        scope.launch { center.state.collect(::show) }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == ACTION_STOP) stopAndOpenApp()
    }

    override fun onStart() {
        super.onStart()
        showDawn()
    }

    override fun onStop() {
        handler.removeCallbacks(rise)
        super.onStop()
    }

    override fun onDestroy() {
        scope.cancel()
        super.onDestroy()
    }

    private fun show(state: AlarmState) {
        if (isLeaving) return
        if (state.phase != AlarmPhase.RINGING) {
            finish()
            return
        }
        val text = state.plan!!.text
        setTitle(text.title) // Read aloud when the screen opens.
        title.text = text.title
        stop.text = text.stopLabel
        snooze.text = text.snoozeLabel
        snooze.visibility = if (state.snoozesLeft > 0) View.VISIBLE else View.GONE
        showDawn()
    }

    private fun showDawn() {
        handler.removeCallbacks(rise)
        val state = center.state.value
        if (state.phase != AlarmPhase.RINGING) return
        val elapsed = AlarmCenter.nowMs() - state.dueMs!!
        val rampMs = state.plan!!.rampMs.coerceAtLeast(1)
        dawn.step = (elapsed * DawnScene.STEPS / rampMs).coerceIn(0, DawnScene.STEPS.toLong()).toInt()
        if (dawn.step < DawnScene.STEPS) handler.postDelayed(rise, DAWN_TICK_MS)
    }

    private fun stopAndOpenApp() {
        if (isLeaving) return
        isLeaving = true
        center.stop()
        val keyguard = getSystemService(KeyguardManager::class.java)
        if (!keyguard.isKeyguardLocked) return openApp()
        keyguard.requestDismissKeyguard(
            this,
            object : KeyguardManager.KeyguardDismissCallback() {
                override fun onDismissSucceeded() = openApp()

                // The alarm is off. The app ends the night when it is opened next.
                override fun onDismissCancelled() = finish()

                override fun onDismissError() = finish()
            },
        )
    }

    private fun openApp() {
        // Before the first unlock the app cannot start yet.
        if (getSystemService(UserManager::class.java).isUserUnlocked) {
            packageManager.getLaunchIntentForPackage(packageName)?.let(::startActivity)
        }
        finish()
    }

    private fun createViews(): View {
        val font = loadFont()
        val density = resources.displayMetrics.density
        val gap = (16 * density).toInt()
        dawn = DawnView(this)
        title = TextView(this).apply { style(font, 28f) }
        val clock =
            TextClock(this).apply {
                format12Hour = "h:mm a"
                format24Hour = "H:mm"
                maxLines = 1
                style(font, 76f)
                // With large text the widest time would not fit in one line.
                val room = resources.displayMetrics.widthPixels - 2f * gap
                val width = paint.measureText("12:00 AM")
                if (width > room) {
                    setPixelFont(font, 76f * room / width / resources.configuration.fontScale)
                }
            }
        val words =
            LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                addView(clock, MATCH_PARENT, WRAP_CONTENT)
                addView(title, MATCH_PARENT, WRAP_CONTENT)
            }
        val picture =
            FrameLayout(this).apply {
                addView(dawn, MATCH_PARENT, MATCH_PARENT)
                addView(words, FrameLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT, Gravity.TOP))
            }
        stop = pixelButton(this, ButtonLook.PRIMARY, font, ::stopAndOpenApp)
        snooze = pixelButton(this, ButtonLook.SECONDARY, font) { center.snooze() }
        val buttons =
            LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER_HORIZONTAL
                val width = minOf(resources.displayMetrics.widthPixels - 2 * gap, (328 * density).toInt())
                addView(snooze, LinearLayout.LayoutParams(width, WRAP_CONTENT))
                addView(
                    stop,
                    LinearLayout.LayoutParams(width, WRAP_CONTENT).apply { topMargin = gap },
                )
            }
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Palette.GROUND)
            addView(picture, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))
            addView(buttons, MATCH_PARENT, WRAP_CONTENT)
            // The picture reaches behind the bars and the camera, the words and buttons do not.
            setOnApplyWindowInsetsListener { _, insets ->
                val (left, top, right, bottom) = barsOf(insets)
                words.setPadding(gap + left, gap * 2 + top, gap + right, 0)
                buttons.setPadding(gap + left, gap, gap + right, gap + bottom)
                insets
            }
            words.setPadding(gap, gap * 2, gap, 0)
            buttons.setPadding(gap, gap, gap, gap)
        }
    }

    private fun barsOf(insets: WindowInsets): List<Int> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val types = WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout()
            insets.getInsets(types).let { listOf(it.left, it.top, it.right, it.bottom) }
        } else {
            @Suppress("DEPRECATION")
            insets.run {
                listOf(
                    systemWindowInsetLeft,
                    systemWindowInsetTop,
                    systemWindowInsetRight,
                    systemWindowInsetBottom,
                )
            }
        }

    private fun TextView.style(font: Typeface, sizeSp: Float) {
        setPixelFont(font, sizeSp)
        setTextColor(Palette.STAR)
        gravity = Gravity.CENTER_HORIZONTAL
    }

    /** The font that Flutter brings along for the rest of the app. */
    private fun loadFont(): Typeface =
        try {
            Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/Jersey10-Regular.ttf")
        } catch (_: RuntimeException) {
            // An alarm in the wrong font is better than none.
            Typeface.MONOSPACE
        }

    companion object {
        const val ACTION_STOP = "com.solodevabu.ni_alarm.STOP"
        private const val DAWN_TICK_MS = 1_000L
    }
}
