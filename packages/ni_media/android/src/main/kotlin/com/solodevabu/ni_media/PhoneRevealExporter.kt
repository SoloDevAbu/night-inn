package com.solodevabu.ni_media

import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.core.content.FileProvider
import java.io.File
import java.io.IOException
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * Makes and shares files with the phone's own encoders. Messages come on the main thread, and the
 * work is done one by one on another.
 */
internal class PhoneRevealExporter(
    private val context: Context,
    private val files: ExportFiles,
    private val worker: CoroutineDispatcher = Dispatchers.IO.limitedParallelism(1),
) : MediaHostApi {
    private class Running(val video: VideoExport, val file: File)

    private var running: Running? = null
    private var isOpening = false

    /** Nobody wants the video that is being opened anymore. */
    private var isUnwanted = false

    override suspend fun beginVideo(format: VideoFormat, audio: List<CueMessage>): ExportProblem? {
        if (isOpening || running != null) return ExportProblem.BUSY
        isOpening = true
        isUnwanted = false
        try {
            return attempt {
                val opened = withContext(worker) { open(format, audio) }
                if (isUnwanted) {
                    withContext(worker) { opened.delete() }
                    throw ExportCancelled()
                }
                running = opened
                null
            }
        } finally {
            isOpening = false
        }
    }

    private fun open(format: VideoFormat, audio: List<CueMessage>): Running {
        if (files.isStorageFull()) throw IOException()
        val soundtrack = if (audio.isEmpty()) null else Soundtrack.load(audio)
        val file = files.start("mp4")
        return try {
            Running(VideoExport(format, soundtrack, file), file)
        } catch (e: Exception) {
            file.delete()
            throw e
        }
    }

    override suspend fun addFrame(rgba: ByteArray): ExportProblem? {
        val running = running ?: return ExportProblem.CANCELLED
        val problem = attempt {
            withContext(worker) { running.video.addFrame(rgba) }
            null
        }
        if (problem != null) discard(running)
        return problem
    }

    override suspend fun finishVideo(): ExportMessage {
        val running = running ?: return ExportMessage(problem = ExportProblem.CANCELLED)
        var path: String? = null
        val problem = attempt {
            path = withContext(worker) {
                running.video.finish()
                running.video.close()
                files.finish(running.file).path
            }
            null
        }
        // A cancel that came too late still counts: nobody waits for the file anymore.
        if (problem != null || this.running !== running) {
            discard(running)
            path?.let { File(it).delete() }
            return ExportMessage(problem = problem ?: ExportProblem.CANCELLED)
        }
        this.running = null
        return ExportMessage(path = path, mimeType = "video/mp4")
    }

    override suspend fun cancelVideo() {
        isUnwanted = true
        val running = running ?: return
        running.video.cancel()
        discard(running)
    }

    private suspend fun discard(ended: Running) {
        if (running === ended) running = null
        withContext(worker) { ended.delete() }
    }

    private fun Running.delete() {
        video.close()
        file.delete()
    }

    override suspend fun exportImage(png: ByteArray): ExportMessage {
        if (isOpening || running != null) return ExportMessage(problem = ExportProblem.BUSY)
        var path: String? = null
        val problem = attempt {
            path = withContext(worker) {
                if (files.isStorageFull()) throw IOException()
                val file = files.start("png")
                try {
                    file.writeBytes(png)
                    files.finish(file).path
                } catch (e: IOException) {
                    file.delete()
                    throw e
                }
            }
            null
        }
        return ExportMessage(path, "image/png".takeIf { problem == null }, problem)
    }

    override suspend fun share(path: String, mimeType: String): Boolean {
        val file = withContext(worker) { files.find(path) } ?: return false
        val authority = "${context.packageName}.ni_media.exports"
        val uri = FileProvider.getUriForFile(context, authority, file)
        val send = Intent(Intent.ACTION_SEND)
            .setType(mimeType)
            .putExtra(Intent.EXTRA_STREAM, uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // Lets the share sheet itself show a preview.
        send.clipData = ClipData.newRawUri(null, uri)
        context.startActivity(
            Intent.createChooser(send, null).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        return true
    }

    override suspend fun deleteExports() = withContext(worker) { files.deleteFinished() }

    /** Flutter is gone, so nobody will ask for the rest. */
    fun detach() {
        isUnwanted = true
        val ended = running ?: return
        running = null
        ended.video.cancel()
        CoroutineScope(worker).launch { ended.delete() }
    }

    private suspend fun attempt(work: suspend () -> ExportProblem?): ExportProblem? = try {
        work()
    } catch (_: ExportCancelled) {
        ExportProblem.CANCELLED
    } catch (_: NoEncoder) {
        ExportProblem.ENCODER_UNAVAILABLE
    } catch (e: IOException) {
        failed(e)
    } catch (e: IllegalStateException) {
        // Also what encoders throw.
        failed(e)
    } catch (e: IllegalArgumentException) {
        // From an encoder or a file that does not like what it got.
        failed(e)
    }

    private fun failed(e: Exception): ExportProblem {
        if (files.isStorageFull()) return ExportProblem.STORAGE_FULL
        // Without the message, which can name a recording.
        Log.w("ni_media", "Export failed: ${e.javaClass.name} at ${e.stackTrace.firstOrNull()}")
        return ExportProblem.FAILED
    }
}
