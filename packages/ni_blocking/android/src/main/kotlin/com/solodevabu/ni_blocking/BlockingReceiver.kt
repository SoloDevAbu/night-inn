package com.solodevabu.ni_blocking

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/** Hears the unlock button on the notice, restarts of the phone, app updates and [arm]. */
class BlockingReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val engine = BlockingEngine.of(context)
        if (intent.action == ACTION_UNLOCK) {
            engine.unlock()
            return
        }
        val plan = engine.current() ?: return
        BlockingService.start(context)
        arm(context, plan)
    }

    internal companion object {
        private const val ACTION_UNLOCK = "com.solodevabu.ni_blocking.UNLOCK"
        private const val ACTION_CHECK = "com.solodevabu.ni_blocking.CHECK"
        private const val CHECK_EVERY_MS = 10 * 60 * 1000L

        fun unlockIntent(context: Context): PendingIntent = pending(context, ACTION_UNLOCK)

        fun checkIntent(context: Context): PendingIntent = pending(context, ACTION_CHECK)

        /**
         * Looks after the service in a while, in case the phone ended it. The alarm does not wake
         * the phone: nobody opens apps while it sleeps.
         */
        fun arm(context: Context, plan: PlanMessage) {
            val alarms = context.getSystemService(AlarmManager::class.java)
            val at = minOf(System.currentTimeMillis() + CHECK_EVERY_MS, plan.untilMs)
            val check = checkIntent(context)
            // Only an exact alarm may start the service from the background. The app has that
            // right for its morning alarm. Without it, this still ends the plan on time.
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()) {
                alarms.setExact(AlarmManager.RTC, at, check)
            } else {
                alarms.set(AlarmManager.RTC, at, check)
            }
        }

        fun disarm(context: Context) =
            context
                .getSystemService(AlarmManager::class.java)
                .cancel(checkIntent(context))

        private fun pending(context: Context, action: String) =
            PendingIntent.getBroadcast(
                context,
                0,
                Intent(context, BlockingReceiver::class.java).setAction(action),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
    }
}
