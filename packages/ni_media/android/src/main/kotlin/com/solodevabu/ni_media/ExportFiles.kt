package com.solodevabu.ni_media

import java.io.File
import java.io.IOException

/**
 * The files that were made to be shared.
 *
 * They are in the cache, because they are only needed until another app has taken its copy.
 */
internal class ExportFiles(cacheDir: File, private val nowMs: () -> Long) {
    private val folder = File(cacheDir, FOLDER)

    /** A new file that does not count as an export before [finish]. */
    fun start(extension: String): File {
        if (!folder.isDirectory && !folder.mkdirs()) throw IOException("No folder for exports")
        // Left behind if the app was killed. Only one export runs at a time.
        unfinished().forEach { it.delete() }
        return File(folder, "night-inn-${nowMs()}.$extension$UNFINISHED")
    }

    fun finish(file: File): File {
        val finished = File(folder, file.name.removeSuffix(UNFINISHED))
        if (!file.renameTo(finished)) throw IOException("Could not keep the export")
        return finished
    }

    /** The export at [path], or null if it is gone or never was one. */
    fun find(path: String): File? {
        val file = File(path).canonicalFile
        val isExport = file.parentFile == folder.canonicalFile && !file.name.endsWith(UNFINISHED)
        return file.takeIf { isExport && it.isFile }
    }

    /** Leaves the one that is being made alone. */
    fun deleteFinished() {
        folder.listFiles().orEmpty().filterNot(::isUnfinished).forEach { it.delete() }
    }

    /** Whether so little space is left that an export is bound to fail. */
    fun isStorageFull(): Boolean {
        val existing = generateSequence(folder) { it.parentFile }.first { it.exists() }
        return existing.usableSpace < SPACE_NEEDED
    }

    private fun unfinished() = folder.listFiles().orEmpty().filter(::isUnfinished)

    private fun isUnfinished(file: File) = file.name.endsWith(UNFINISHED)

    companion object {
        /** Also in res/xml/ni_media_exports.xml. */
        const val FOLDER = "ni_media_exports"
        private const val UNFINISHED = ".part"
        private const val SPACE_NEEDED = 40_000_000L
    }
}
