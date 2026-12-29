package com.solodevabu.ni_widget

import android.content.Context
import android.util.AtomicFile
import android.util.Log
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException

/**
 * Keeps the plan in one file, which is replaced as a whole, so that text and pictures always belong
 * together.
 */
internal class WidgetStore(context: Context) {
    private val file = AtomicFile(File(context.filesDir, "ni_widget.bin"))

    /** Throws an [IOException] if the phone cannot save, such as when its storage is full. */
    fun save(plan: WidgetPlan) {
        val bytes = ByteArrayOutputStream().also { DataOutputStream(it).writePlan(plan) }.toByteArray()
        val stream = file.startWrite()
        try {
            stream.write(bytes)
            file.finishWrite(stream)
        } catch (error: IOException) {
            file.failWrite(stream)
            throw error
        }
    }

    /** Null before the app has sent anything. */
    fun load(): WidgetPlan? =
        try {
            DataInputStream(file.openRead().buffered()).use { it.readPlan() }
        } catch (_: FileNotFoundException) {
            null
        } catch (error: IOException) {
            // The app writes a new one when it starts. Until then the widget invites to open it.
            Log.w("ni_widget", "The saved widget cannot be read", error)
            null
        }

    private fun DataOutputStream.writePlan(plan: WidgetPlan) {
        writeInt(VERSION)
        writeInt(plan.entries.size)
        for ((fromMs, content) in plan.entries) {
            writeLong(fromMs)
            writeText(content.title)
            writeText(content.message)
            writeText(content.label)
            writeBoolean(content.picture != null)
            content.picture?.let { writeText(it) }
        }
        writeInt(plan.pictures.size)
        for ((name, picture) in plan.pictures) {
            writeText(name)
            writeLong(picture.focusLeft)
            writeLong(picture.focusTop)
            writeLong(picture.focusWidth)
            writeLong(picture.focusHeight)
            writeBytes(picture.png)
        }
    }

    private fun DataInputStream.readPlan(): WidgetPlan {
        val version = readInt()
        if (version != VERSION) throw IOException("Written by another version: $version")
        val entries =
            List(readSize()) {
                EntryMessage(
                    fromMs = readLong(),
                    content =
                        InnWidgetContent(
                            title = readText(),
                            message = readText(),
                            label = readText(),
                            picture = if (readBoolean()) readText() else null,
                        ),
                )
            }
        if (entries.isEmpty()) throw IOException("Nothing to show")
        val pictures =
            List(readSize()) {
                    readText() to
                        InnWidgetPicture(
                            focusLeft = readLong(),
                            focusTop = readLong(),
                            focusWidth = readLong(),
                            focusHeight = readLong(),
                            png = readBytes(readSize()),
                        )
                }
                .toMap()
        return WidgetPlan(entries, pictures)
    }

    private fun DataOutputStream.writeBytes(bytes: ByteArray) {
        writeInt(bytes.size)
        write(bytes)
    }

    private fun DataOutputStream.writeText(text: String) = writeBytes(text.toByteArray())

    private fun DataInputStream.readText() = String(readBytes(readSize()))

    private fun DataInputStream.readBytes(size: Int) = ByteArray(size).also { readFully(it) }

    /** A broken file must not make the app ask for gigabytes. */
    private fun DataInputStream.readSize(): Int =
        readInt().also { if (it !in 0..MAX_SIZE) throw IOException("Not a size: $it") }

    private companion object {
        const val VERSION = 1
        const val MAX_SIZE = 16 * 1024 * 1024
    }
}
