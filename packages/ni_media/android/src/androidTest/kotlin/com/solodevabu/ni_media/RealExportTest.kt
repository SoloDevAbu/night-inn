package com.solodevabu.ni_media

import android.content.ContextWrapper
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Color
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import androidx.core.content.FileProvider
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withContext
import kotlinx.coroutines.yield

/** Makes real files with the encoders of the device, and reads them back. */
class RealExportTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext
    private val folder = File(context.cacheDir, ExportFiles.FOLDER)
    private val exporter =
        PhoneRevealExporter(context, ExportFiles(context.cacheDir, System::currentTimeMillis))

    /** The size that the app uses. */
    private val format = VideoFormat(width = 180, height = 320, scale = 6, framesPerSecond = 15)

    @BeforeTest
    @AfterTest
    fun clean() {
        folder.deleteRecursively()
    }

    /** Messages come on the main thread in the app too. */
    private fun <T> onMain(work: suspend () -> T): T =
        runBlocking { withContext(Dispatchers.Main) { work() } }

    /** Red at the top left, green at the top right, blue below, and a white dot of one art pixel. */
    private fun frame(): ByteArray {
        val rgba = ByteBuffer.allocate(180 * 320 * 4)
        for (y in 0 until 320) {
            for (x in 0 until 180) {
                val color = when {
                    x == 50 && y == 250 -> 0xFFFFFFFF
                    y >= 160 -> 0x2040C0FF
                    x < 90 -> 0xC83030FF
                    else -> 0x30A050FF
                }
                rgba.putInt(color.toInt())
            }
        }
        return rgba.array()
    }

    private fun makeVideo(frames: Int, audio: List<CueMessage> = emptyList()): File = onMain {
        assertNull(exporter.beginVideo(format, audio))
        repeat(frames) { assertNull(exporter.addFrame(frame())) }
        val message = exporter.finishVideo()
        assertNull(message.problem)
        assertEquals("video/mp4", message.mimeType)
        File(assertNotNull(message.path))
    }

    private fun beep(): File {
        val samples = ShortArray(Soundtrack.SAMPLE_RATE) {
            (12_000 * sin(2 * PI * 440 * it / Soundtrack.SAMPLE_RATE)).toInt().toShort()
        }
        val bytes = ByteBuffer.allocate(44 + samples.size * 2).order(ByteOrder.LITTLE_ENDIAN)
        bytes.put("RIFF".toByteArray()).putInt(36 + samples.size * 2)
        bytes.put("WAVEfmt ".toByteArray()).putInt(16).putShort(1).putShort(1)
        bytes.putInt(Soundtrack.SAMPLE_RATE).putInt(Soundtrack.SAMPLE_RATE * 2)
        bytes.putShort(2).putShort(16).put("data".toByteArray()).putInt(samples.size * 2)
        samples.forEach(bytes::putShort)
        return File(context.cacheDir, "beep.wav").apply { writeBytes(bytes.array()) }
    }

    private fun tracksOf(video: File): Map<String, MediaFormat> {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(video.path)
            return (0 until extractor.trackCount).map(extractor::getTrackFormat)
                .associateBy { it.getString(MediaFormat.KEY_MIME)!! }
        } finally {
            extractor.release()
        }
    }

    private fun assertNear(expected: Int, bitmap: Bitmap, x: Int, y: Int) {
        val color = bitmap.getPixel(x, y)
        val isNear = listOf<(Int) -> Int>(Color::red, Color::green, Color::blue)
            .all { abs(it(expected) - it(color)) <= 24 }
        assertTrue(isNear, "At $x, $y: ${Integer.toHexString(color)}")
    }

    @Test
    fun makesAVideoWithTheRightSizeLengthAndColors() {
        val video = makeVideo(frames = 45)
        assertEquals(folder, video.parentFile)
        val tracks = tracksOf(video)
        assertEquals(setOf("video/avc"), tracks.keys)

        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(video.path)
            fun read(key: Int) = assertNotNull(retriever.extractMetadata(key)).toInt()
            assertEquals(1080, read(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH))
            assertEquals(1920, read(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT))
            val length = read(MediaMetadataRetriever.METADATA_KEY_DURATION)
            assertTrue(length in 2_850..3_100, "$length ms")

            for (timeUs in listOf(0L, 2_000_000L)) {
                val picture = assertNotNull(
                    retriever.getFrameAtTime(timeUs, MediaMetadataRetriever.OPTION_CLOSEST),
                )
                assertNear(0xFFC83030.toInt(), picture, 200, 300)
                assertNear(0xFF30A050.toInt(), picture, 800, 300)
                assertNear(0xFF2040C0.toInt(), picture, 800, 1500)
                // The middle of the dot, and the art pixels beside it.
                assertNear(0xFFFFFFFF.toInt(), picture, 303, 1503)
                assertNear(0xFF2040C0.toInt(), picture, 295, 1503)
                assertNear(0xFF2040C0.toInt(), picture, 310, 1503)
            }
        } finally {
            retriever.release()
        }
    }

    @Test
    fun playsASoundAtItsTime() {
        val video = makeVideo(frames = 45, audio = listOf(CueMessage(beep().path, 1_000)))
        val tracks = tracksOf(video)
        assertEquals(setOf("video/avc", "audio/mp4a-latm"), tracks.keys)
        val length = tracks.getValue("audio/mp4a-latm").getLong(MediaFormat.KEY_DURATION)
        assertTrue(length in 2_800_000..3_300_000, "$length us")

        val loudness = loudnessOf(video)
        assertTrue(loudness(200, 800) < 200, "Silent before: ${loudness(200, 800)}")
        assertTrue(loudness(1_200, 1_800) > 5_000, "Loud: ${loudness(1_200, 1_800)}")
        assertTrue(loudness(2_300, 2_800) < 200, "Silent after: ${loudness(2_300, 2_800)}")
    }

    /** Decodes the sound. The result gives the average between two times in milliseconds. */
    private fun loudnessOf(video: File): (Int, Int) -> Double {
        val extractor = MediaExtractor()
        extractor.setDataSource(video.path)
        val track = (0 until extractor.trackCount).first {
            extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)!!.startsWith("audio/")
        }
        extractor.selectTrack(track)
        val format = extractor.getTrackFormat(track)
        val codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        codec.configure(format, null, null, 0)
        codec.start()
        val sums = mutableMapOf<Long, Pair<Double, Int>>()
        val info = MediaCodec.BufferInfo()
        do {
            val input = codec.dequeueInputBuffer(10_000)
            if (input >= 0) {
                val size = extractor.readSampleData(codec.getInputBuffer(input)!!, 0)
                if (size < 0) {
                    codec.queueInputBuffer(input, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                } else {
                    codec.queueInputBuffer(input, 0, size, extractor.sampleTime, 0)
                    extractor.advance()
                }
            }
            val output = codec.dequeueOutputBuffer(info, 10_000)
            if (output >= 0) {
                val samples = codec.getOutputBuffer(output)!!
                    .order(ByteOrder.nativeOrder()).asShortBuffer()
                val slot = info.presentationTimeUs / 1_000
                val count = info.size / 2
                val sum = (0 until count).sumOf { abs(samples.get(it).toInt()).toDouble() }
                sums[slot] = sum to count
                codec.releaseOutputBuffer(output, false)
            }
        } while (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM == 0)
        codec.release()
        extractor.release()
        return { from, to ->
            val parts = sums.filterKeys { it in from..to }.values
            parts.sumOf { it.first } / parts.sumOf { it.second }.coerceAtLeast(1)
        }
    }

    @Test
    fun makesOneVideoAtATimeAndDeletesACancelledOne() {
        onMain {
            assertNull(exporter.beginVideo(format, emptyList()))
            assertEquals(ExportProblem.BUSY, exporter.beginVideo(format, emptyList()))
            assertEquals(ExportProblem.BUSY, exporter.exportImage(byteArrayOf(1)).problem)
            assertNull(exporter.addFrame(frame()))
            exporter.cancelVideo()
            assertEquals(ExportProblem.CANCELLED, exporter.addFrame(frame()))
            assertEquals(ExportProblem.CANCELLED, exporter.finishVideo().problem)
        }
        assertEquals(emptyList(), folder.list().orEmpty().toList())
        assertTrue(makeVideo(frames = 2).length() > 0)
    }

    @Test
    fun aCancelInTheMiddleOfAFrameOrTheEndLeavesNothing() {
        for (work in listOf<suspend () -> ExportProblem?>(
            { exporter.addFrame(frame()) },
            { exporter.finishVideo().problem },
        )) {
            onMain {
                assertNull(exporter.beginVideo(format, emptyList()))
                repeat(3) { assertNull(exporter.addFrame(frame())) }
                val slow = CoroutineScope(Dispatchers.Main).async { work() }
                yield()
                exporter.cancelVideo()
                val problem = slow.await()
                // A frame can be done before the cancel arrives.
                assertTrue(problem == null || problem == ExportProblem.CANCELLED, "$problem")
            }
            assertEquals(emptyList(), folder.list().orEmpty().toList())
        }
    }

    @Test
    fun aCancelOrTheEndOfFlutterWhileAVideoOpensLeavesNothing() {
        for (end in listOf<suspend () -> Unit>({ exporter.cancelVideo() }, { exporter.detach() })) {
            onMain {
                val opening = CoroutineScope(Dispatchers.Main).async {
                    exporter.beginVideo(format, emptyList())
                }
                yield()
                end()
                assertEquals(ExportProblem.CANCELLED, opening.await())
                assertEquals(ExportProblem.CANCELLED, exporter.addFrame(frame()))
            }
            assertEquals(emptyList(), folder.list().orEmpty().toList())
        }
        assertTrue(makeVideo(frames = 2).length() > 0)
    }

    @Test
    fun aFrameOfTheWrongSizeEndsTheVideo() {
        onMain {
            assertNull(exporter.beginVideo(format, emptyList()))
            assertEquals(ExportProblem.FAILED, exporter.addFrame(byteArrayOf(1)))
        }
        assertEquals(emptyList(), folder.list().orEmpty().toList())
    }

    @Test
    fun aSoundThatIsGoneMakesNoVideo() {
        val cues = listOf(CueMessage("${context.cacheDir}/gone.wav", 0))
        assertEquals(ExportProblem.FAILED, onMain { exporter.beginVideo(format, cues) })
        assertEquals(emptyList(), folder.list().orEmpty().toList())
    }

    @Test
    fun aSizeThatNoEncoderTakesIsRefused() {
        val huge = VideoFormat(width = 20_000, height = 20_000, scale = 2, framesPerSecond = 15)
        assertEquals(
            ExportProblem.ENCODER_UNAVAILABLE,
            onMain { exporter.beginVideo(huge, emptyList()) },
        )
        assertEquals(emptyList(), folder.list().orEmpty().toList())
    }

    @Test
    fun lendsOnlyExportsToOtherApps() {
        val message = onMain { exporter.exportImage(byteArrayOf(1, 2, 3)) }
        val file = File(assertNotNull(message.path))
        assertEquals("image/png", message.mimeType)

        val authority = "${context.packageName}.ni_media.exports"
        val uri = FileProvider.getUriForFile(context, authority, file)
        val bytes = context.contentResolver.openInputStream(uri)!!.use { it.readBytes() }
        assertEquals(listOf<Byte>(1, 2, 3), bytes.toList())
        assertEquals("image/png", context.contentResolver.getType(uri))
        assertFailsWith<IllegalArgumentException> {
            FileProvider.getUriForFile(context, authority, File(context.cacheDir, "beep.wav"))
        }

        onMain { exporter.deleteExports() }
        assertFalse(file.exists())
        assertFalse(onMain { exporter.share(file.path, "image/png") })
    }

    @Test
    fun opensTheShareSheet() {
        val message = onMain { exporter.exportImage(byteArrayOf(1, 2, 3)) }
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        // Only takes note, so that no sheet stays open over the next test.
        var opened: Intent? = null
        val listening = object : ContextWrapper(context) {
            override fun startActivity(intent: Intent) {
                opened = intent
            }
        }
        val sharing = PhoneRevealExporter(
            listening,
            ExportFiles(context.cacheDir, System::currentTimeMillis),
        )
        assertTrue(onMain { sharing.share(message.path!!, message.mimeType!!) })
        instrumentation.waitForIdleSync()

        val sheet = assertNotNull(opened)
        assertEquals(Intent.ACTION_CHOOSER, sheet.action)
        @Suppress("DEPRECATION")
        val send = assertNotNull(sheet.getParcelableExtra<Intent>(Intent.EXTRA_INTENT))
        assertEquals(Intent.ACTION_SEND, send.action)
        assertEquals("image/png", send.type)
        assertTrue(send.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0)
    }
}
