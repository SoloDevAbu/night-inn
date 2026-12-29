package com.solodevabu.ni_night

import android.os.SystemClock
import android.util.Log
import androidx.test.platform.app.InstrumentationRegistry
import java.util.Random
import kotlin.test.Test
import kotlin.test.assertTrue

/** The detector runs about 60,000 times in a night, so its price is most of the battery budget. */
class DetectorCostTest {
    @Test
    fun usesLittleProcessorTime() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val random = Random(1)
        val window = ShortArray(WINDOW_SAMPLES) { (random.nextGaussian() * 300).toInt().toShort() }
        val costMs = YamnetClassifier.load(context.assets, TEST_MODEL).use { classifier ->
            // The first ones also prepare the model.
            repeat(10) { classifier.classify(window) }
            val before = SystemClock.currentThreadTimeMillis()
            repeat(ROUNDS) { classifier.classify(window) }
            (SystemClock.currentThreadTimeMillis() - before).toDouble() / ROUNDS
        }
        val share = 100 * costMs / HOP_MS
        Log.i("PERF", "DETECTOR {\"msPerWindow\": %.2f, \"percentOfACore\": %.2f}".format(costMs, share))
        assertTrue(share < BUDGET_PERCENT, "Takes $share% of a processor core all night")
    }

    private companion object {
        const val ROUNDS = 200
        const val BUDGET_PERCENT = 10
    }
}
