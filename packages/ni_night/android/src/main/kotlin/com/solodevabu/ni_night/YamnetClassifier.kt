package com.solodevabu.ni_night

import android.content.res.AssetManager
import java.io.Closeable
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.abs
import kotlin.math.max
import org.tensorflow.lite.Interpreter

/** Runs YAMNet, which knows 521 kinds of sound, on the phone. */
internal class YamnetClassifier(model: ByteArray) : SoundClassifier, Closeable {
    private val interpreter = Interpreter(
        ByteBuffer.allocateDirect(model.size).order(ByteOrder.nativeOrder()).apply {
            put(model)
            rewind()
        },
        Interpreter.Options().setNumThreads(1),
    )
    private val input =
        ByteBuffer.allocateDirect(WINDOW_SAMPLES * Float.SIZE_BYTES).order(ByteOrder.nativeOrder())
    private val output = arrayOf(FloatArray(CLASSES))

    override fun classify(window: ShortArray): Scores {
        val gain = gainFor(window)
        input.rewind()
        for (sample in window) input.putFloat(sample * gain)
        input.rewind()
        interpreter.run(input, output)
        val scores = output[0]
        return Scores(snoring = scores[SNORING], speech = SPEECH.maxOf { scores[it] })
    }

    override fun close() = interpreter.close()

    companion object {
        /** The path of the Flutter asset, which the app bundles. */
        const val ASSET = "assets/models/yamnet/yamnet.tflite"

        private const val CLASSES = 521

        // Rows of the label list inside the model file.
        private const val SNORING = 38

        /** Speech, child speech, conversation, narration, babbling, shout and whispering. */
        private val SPEECH = intArrayOf(0, 1, 2, 3, 4, 6, 12)

        private const val LOUD_ENOUGH = 0.5f
        private const val MOST_GAIN = 8f

        fun load(assets: AssetManager, path: String): YamnetClassifier =
            YamnetClassifier(assets.open(path).use { it.readBytes() })

        /**
         * Turns samples into the range from -1 to 1 and makes a sleeper louder who is far from the
         * phone, up to a limit that keeps the hiss of a silent room quiet.
         */
        fun gainFor(window: ShortArray): Float {
            val peak = window.maxOf { abs(it.toInt()) } / FULL_SCALE
            return (LOUD_ENOUGH / max(peak, 0.001f)).coerceIn(1f, MOST_GAIN) / FULL_SCALE
        }

        private const val FULL_SCALE = 32_768f
    }
}
