package com.solodevabu.ni_media

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaCodecList
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** The user does not want the video anymore. */
internal class ExportCancelled : Exception()

/** The phone has no encoder that takes this video. */
internal class NoEncoder : Exception()

/**
 * Writes one MP4 file with H.264 video, and with AAC sound if there is a [soundtrack].
 *
 * Call everything but [cancel] from one thread at a time, and [close] it in any case.
 */
internal class VideoExport(
    private val format: VideoFormat,
    private val soundtrack: Soundtrack?,
    file: File,
) : AutoCloseable {
    private val width = (format.width * format.scale).toInt()
    private val height = (format.height * format.scale).toInt()
    private val opened = mutableListOf<AutoCloseable>()
    private val movie: Movie
    private val video: Encoder
    private val sound: Encoder?
    private val converter: FrameConverter
    private var frames = 0L
    private var samples = 0L

    @Volatile private var isCancelled = false

    init {
        try {
            movie = Movie(file, tracks = if (soundtrack == null) 1 else 2).also { opened += it }
            video = openEncoder(videoFormat())
            sound = soundtrack?.let { openEncoder(soundFormat()) }
            // Last, because it takes memory for a size that an encoder may refuse.
            converter =
                FrameConverter(format.width.toInt(), format.height.toInt(), format.scale.toInt())
        } catch (e: Exception) {
            close()
            throw e
        }
    }

    /** Whatever is going on stops soon and throws [ExportCancelled]. From any thread. */
    fun cancel() {
        isCancelled = true
    }

    fun addFrame(rgba: ByteArray) {
        require(rgba.size.toLong() == format.width * format.height * 4) { "Wrong frame size" }
        video.feed(timeOf(frames)) { codec, index ->
            // Asked for first, because the buffer cannot be used once there is an image.
            val size = checkNotNull(codec.getInputBuffer(index)).capacity()
            val (y, u, v) = checkNotNull(codec.getInputImage(index)) { "No input image" }
                .planes.map { Plane(it.buffer, it.rowStride, it.pixelStride) }
            converter.convert(rgba, y, u, v)
            size
        }
        frames++
        addSound()
    }

    /** Ends the file. It can be used after [close]. */
    fun finish() {
        check(frames > 0) { "A video needs a frame" }
        video.end(timeOf(frames))
        sound?.end(samples * MICROS / Soundtrack.SAMPLE_RATE)
        movie.end()
    }

    override fun close() {
        opened.asReversed().forEach { it.close() }
        opened.clear()
    }

    /** As much as the frames so far last, so that both arrive in the file side by side. */
    private fun addSound() {
        if (sound == null || soundtrack == null) return
        val until = frames * Soundtrack.SAMPLE_RATE / format.framesPerSecond
        while (samples < until) {
            sound.feed(samples * MICROS / Soundtrack.SAMPLE_RATE) { codec, index ->
                val buffer = checkNotNull(codec.getInputBuffer(index))
                val room = (buffer.capacity() / Short.SIZE_BYTES).toLong()
                val count = minOf(until - samples, room).toInt()
                buffer.clear()
                // Codecs want the byte order of the phone, which this view has.
                buffer.order(ByteOrder.nativeOrder()).asShortBuffer()
                    .put(soundtrack.read(samples, count))
                samples += count
                count * Short.SIZE_BYTES
            }
        }
    }

    private fun timeOf(frame: Long) = frame * MICROS / format.framesPerSecond

    private fun videoFormat() = MediaFormat.createVideoFormat(VIDEO, width, height).apply {
        val pixelsPerSecond = width * height * format.framesPerSecond
        setInteger(
            MediaFormat.KEY_COLOR_FORMAT,
            MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible,
        )
        // Plenty for flat colors, but hard edges need it.
        setInteger(
            MediaFormat.KEY_BIT_RATE,
            (pixelsPerSecond / 5).coerceIn(1_000_000, 8_000_000).toInt(),
        )
        setInteger(MediaFormat.KEY_FRAME_RATE, format.framesPerSecond.toInt())
        setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        // What FrameConverter makes.
        setInteger(MediaFormat.KEY_COLOR_STANDARD, MediaFormat.COLOR_STANDARD_BT709)
        setInteger(MediaFormat.KEY_COLOR_RANGE, MediaFormat.COLOR_RANGE_LIMITED)
        setInteger(MediaFormat.KEY_COLOR_TRANSFER, MediaFormat.COLOR_TRANSFER_SDR_VIDEO)
    }

    private fun soundFormat() =
        MediaFormat.createAudioFormat(SOUND, Soundtrack.SAMPLE_RATE, 1).apply {
            setInteger(
                MediaFormat.KEY_AAC_PROFILE,
                MediaCodecInfo.CodecProfileLevel.AACObjectLC,
            )
            setInteger(MediaFormat.KEY_BIT_RATE, 48_000)
        }

    /** Tries every encoder of the phone, the preferred one first: some only look able. */
    private fun openEncoder(format: MediaFormat): Encoder {
        val type = format.getString(MediaFormat.KEY_MIME)!!
        val able = MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos.filter { info ->
            info.isEncoder && type in info.supportedTypes &&
                info.getCapabilitiesForType(type).isFormatSupported(format)
        }
        for (info in able) {
            val codec = try {
                MediaCodec.createByCodecName(info.name)
            } catch (_: IOException) {
                continue
            }
            try {
                codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
                codec.start()
                return Encoder(codec).also { opened += it }
            } catch (_: IllegalStateException) {
                codec.release()
            } catch (_: IllegalArgumentException) {
                codec.release()
            }
        }
        throw NoEncoder()
    }

    /** One encoder, whose output goes to the [movie]. */
    private inner class Encoder(private val codec: MediaCodec) : AutoCloseable {
        private val info = MediaCodec.BufferInfo()
        private var track = -1

        /** Has [fill] write into an input buffer and return how many bytes that were. */
        fun feed(timeUs: Long, fill: (MediaCodec, Int) -> Int) {
            val index = waitFor { codec.dequeueInputBuffer(WAIT_US).takeIf { it >= 0 } }
            codec.queueInputBuffer(index, 0, fill(codec, index), timeUs, 0)
            drain(waitUs = 0)
        }

        fun end(timeUs: Long) {
            val index = waitFor { codec.dequeueInputBuffer(WAIT_US).takeIf { it >= 0 } }
            codec.queueInputBuffer(index, 0, 0, timeUs, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
            waitFor { Unit.takeIf { drain(WAIT_US) } }
        }

        /** An encoder that has no room needs its output taken first. */
        private fun <T : Any> waitFor(attempt: () -> T?): T {
            val giveUpAt = System.nanoTime() + PATIENCE_NS
            while (true) {
                if (isCancelled) throw ExportCancelled()
                attempt()?.let { return it }
                drain(waitUs = 0)
                check(System.nanoTime() < giveUpAt) { "The encoder is stuck" }
            }
        }

        /** Takes what is ready. Returns whether that was the end. */
        private fun drain(waitUs: Long): Boolean {
            while (true) {
                val index = codec.dequeueOutputBuffer(info, waitUs)
                when {
                    // Some encoders say it again later, which changes nothing in the file.
                    index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED ->
                        if (track < 0) track = movie.addTrack(codec.outputFormat)
                    index == MediaCodec.INFO_TRY_AGAIN_LATER -> return false
                    index >= 0 -> {
                        // The format has the setup data already.
                        val isSetup = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                        if (info.size > 0 && !isSetup) {
                            movie.write(track, checkNotNull(codec.getOutputBuffer(index)), info)
                        }
                        codec.releaseOutputBuffer(index, false)
                        if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return true
                    }
                }
            }
        }

        override fun close() = codec.release()
    }

    private companion object {
        const val VIDEO = MediaFormat.MIMETYPE_VIDEO_AVC
        const val SOUND = MediaFormat.MIMETYPE_AUDIO_AAC
        const val MICROS = 1_000_000L
        const val WAIT_US = 10_000L
        const val PATIENCE_NS = 10_000_000_000L
    }
}

/** An MP4 file. It cannot start before all of its [tracks] are known, so it keeps what comes first. */
private class Movie(file: File, private val tracks: Int) : AutoCloseable {
    private class Sample(val track: Int, val data: ByteBuffer, val info: MediaCodec.BufferInfo)

    private val muxer = MediaMuxer(file.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
    private val waiting = mutableListOf<Sample>()
    private var known = 0

    fun addTrack(format: MediaFormat): Int {
        val track = muxer.addTrack(format)
        if (++known == tracks) {
            muxer.start()
            for (sample in waiting) muxer.writeSampleData(sample.track, sample.data, sample.info)
            waiting.clear()
        }
        return track
    }

    fun write(track: Int, data: ByteBuffer, info: MediaCodec.BufferInfo) {
        if (known == tracks) return muxer.writeSampleData(track, data, info)
        data.position(info.offset).limit(info.offset + info.size)
        val copy = ByteBuffer.allocateDirect(info.size).put(data)
        copy.flip()
        val copyInfo = MediaCodec.BufferInfo()
        copyInfo.set(0, info.size, info.presentationTimeUs, info.flags)
        waiting += Sample(track, copy, copyInfo)
    }

    /** Throws if the file is not complete. */
    fun end() = muxer.stop()

    override fun close() {
        // Android ends the file first, which fails for one that was broken off. Only the second
        // call then lets go of it.
        repeat(2) {
            try {
                return muxer.release()
            } catch (_: IllegalStateException) {
            }
        }
    }
}
