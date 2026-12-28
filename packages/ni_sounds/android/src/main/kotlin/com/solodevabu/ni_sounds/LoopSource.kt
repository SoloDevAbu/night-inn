package com.solodevabu.ni_sounds

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.util.Log
import io.flutter.FlutterInjector
import java.io.IOException
import java.nio.ByteOrder
import kotlin.math.roundToInt
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Reads the loops from the app's assets/audio/ambient folder. */
internal class LoopSource(private val context: Context) : LoopLibrary {
    /** Only the sounds in use, because each takes 4 to 6 MB. */
    private val loaded = mutableMapOf<AmbientSound, AmbientLoop>()

    override suspend fun load(sound: AmbientSound): AmbientLoop? =
        loaded[sound] ?: withContext(Dispatchers.IO) { read(sound) }?.also { loaded[sound] = it }

    override fun forget() = loaded.clear()

    private fun read(sound: AmbientSound): AmbientLoop? {
        val asset =
            when (sound) {
                AmbientSound.RAIN -> "assets/audio/ambient/rain.ogg"
                AmbientSound.FIREPLACE -> "assets/audio/ambient/fireplace.ogg"
            }
        return try {
            cutLoop(decode(FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)))
        } catch (e: IOException) {
            refuse(sound, e)
        } catch (e: IllegalStateException) {
            // What MediaCodec throws when it fails.
            refuse(sound, e)
        } catch (e: IllegalArgumentException) {
            refuse(sound, e)
        }
    }

    private fun refuse(sound: AmbientSound, reason: Exception): AmbientLoop? {
        Log.w("ni_sounds", "Cannot decode $sound", reason)
        return null
    }

    private fun decode(asset: String): ShortArray {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            context.assets.openFd(asset).use {
                extractor.setDataSource(it.fileDescriptor, it.startOffset, it.length)
            }
            val format = extractor.getTrackFormat(0)
            extractor.selectTrack(0)
            codec = MediaCodec.createDecoderByType(checkNotNull(format.getString(MediaFormat.KEY_MIME)))
            codec.configure(format, null, null, 0)
            codec.start()
            return decode(extractor, codec, format.getLong(MediaFormat.KEY_DURATION))
        } finally {
            codec?.release()
            extractor.release()
        }
    }

    private fun decode(extractor: MediaExtractor, codec: MediaCodec, durationUs: Long): ShortArray {
        // With room for a decoder that returns a little more than it should.
        var samples = ShortArray(((durationUs / 1_000_000.0 + 0.5) * LoopMixer.SAMPLE_RATE).toInt() * 2)
        var size = 0
        var inputDone = false
        var idle = 0
        val info = MediaCodec.BufferInfo()
        while (true) {
            if (!inputDone) {
                val index = codec.dequeueInputBuffer(WAIT_US)
                if (index >= 0) {
                    val read = extractor.readSampleData(checkNotNull(codec.getInputBuffer(index)), 0)
                    inputDone = read < 0
                    val flags = if (inputDone) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0
                    codec.queueInputBuffer(index, 0, read.coerceAtLeast(0), extractor.sampleTime.coerceAtLeast(0), flags)
                    extractor.advance()
                }
            }
            val index = codec.dequeueOutputBuffer(info, WAIT_US)
            if (index < 0) {
                // A broken decoder must not hold up the app forever.
                check(++idle < MAX_IDLE) { "The decoder is stuck" }
                continue
            }
            idle = 0
            if (info.size > 0) {
                checkFormat(codec.getOutputFormat(index))
                val buffer = checkNotNull(codec.getOutputBuffer(index))
                buffer.position(info.offset).limit(info.offset + info.size)
                val shorts = buffer.order(ByteOrder.nativeOrder()).asShortBuffer()
                val count = shorts.remaining()
                if (size + count > samples.size) samples = samples.copyOf((size + count) * 2)
                shorts.get(samples, size, count)
                size += count
            }
            codec.releaseOutputBuffer(index, false)
            if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return samples.copyOf(size)
        }
    }

    private fun checkFormat(format: MediaFormat) {
        val encoding =
            if (format.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                format.getInteger(MediaFormat.KEY_PCM_ENCODING)
            } else {
                AudioFormat.ENCODING_PCM_16BIT
            }
        check(
            format.getInteger(MediaFormat.KEY_SAMPLE_RATE) == LoopMixer.SAMPLE_RATE &&
                format.getInteger(MediaFormat.KEY_CHANNEL_COUNT) == 2 &&
                encoding == AudioFormat.ENCODING_PCM_16BIT,
        ) { "Unexpected format $format" }
    }

    companion object {
        private const val WAIT_US = 10_000L
        private const val MAX_IDLE = 500

        /** What tool/audio/make_ambient.dart adds at each end of a file. */
        private const val PADDING = LoopMixer.SAMPLE_RATE / 4
        private const val BLEND = LoopMixer.SAMPLE_RATE / 20

        /**
         * Takes one loop out of a decoded file. A file holds a whole number of
         * seconds, with sound from the other end of the loop around it. So any
         * piece of that length repeats without a seam, even if the decoder left
         * out a few samples at the start.
         *
         * Compression makes the two ends differ slightly, so they are blended.
         */
        fun cutLoop(file: ShortArray): AmbientLoop {
            val frames = file.size / 2
            val length =
                ((frames - 2 * PADDING) / LoopMixer.SAMPLE_RATE.toDouble()).roundToInt() * LoopMixer.SAMPLE_RATE
            val start = PADDING / 2
            check(length > 0 && start + length + BLEND <= frames) { "Too short: $frames frames" }
            val loop = file.copyOfRange(start * 2, (start + length) * 2)
            for (i in 0 until BLEND * 2) {
                val part = (i / 2) / BLEND.toFloat()
                val after = file[(start + length) * 2 + i]
                loop[i] = (after * (1 - part) + loop[i] * part).roundToInt().toShort()
            }
            return AmbientLoop(loop)
        }
    }
}
