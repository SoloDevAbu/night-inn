package com.solodevabu.ni_night

import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.UUID
import org.json.JSONException
import org.json.JSONObject

/**
 * Keeps what was heard in the app's private storage.
 *
 * Clips are in [clipFolder], which the app empties when the user deletes everything, so nothing else
 * may be in there. [folder] holds the reports and the list of sounds, without any audio.
 */
internal class NightStore(
    private val folder: File,
    private val clipFolder: File,
    private val hasPermission: () -> Boolean = { true },
) {
    /** How the recording of a night goes. [endMs] is null while it is under way. */
    data class Report(
        val nightId: String,
        val startMs: Long,
        val untilMs: Long,
        val missedMs: Long,
        /** The last time that recording is known to have worked. */
        val aliveMs: Long,
        val endMs: Long? = null,
        val end: RecordingEnd? = null,
    )

    private val nights = File(folder, "nights")
    private val unfinishedClip = File(folder, "unfinished.wav")

    /** The night that is being recorded. Any other report without an end broke off. */
    private var activeNight: String? = null

    /**
     * Saves how reports ended that are still open although nothing records. Without space for that,
     * [report] goes on working it out each time.
     */
    @Synchronized
    fun closeBroken() {
        unfinishedClip.delete()
        for (night in nights.listFiles().orEmpty()) {
            val report = readReport(night) ?: continue
            if (report.end != null || report.nightId == activeNight) continue
            try {
                save(broken(report))
            } catch (_: IOException) {
                return
            }
        }
    }

    /** The phone was off, Android stopped the app, or there was no space to save the end. */
    private fun broken(report: Report): Report {
        val end = when {
            !wantedMark(report.nightId).exists() -> RecordingEnd.STOPPED
            report.untilMs - report.aliveMs <= ALIVE_EVERY_MS -> RecordingEnd.FINISHED
            // Android stops an app when the user takes a permission away.
            !hasPermission() -> RecordingEnd.PERMISSION_LOST
            else -> RecordingEnd.INTERRUPTED
        }
        val endMs = if (end == RecordingEnd.FINISHED) report.untilMs else report.aliveMs
        return report.copy(endMs = endMs, end = end)
    }

    /**
     * Remembers that a night was stopped on purpose, even if the phone is too full to save its end.
     * Deleting a file always works, so the file means that recording is wanted.
     */
    @Synchronized
    fun markStopped(nightId: String) {
        wantedMark(nightId).delete()
    }

    /** Opens the report of a night, or continues it after a break. */
    @Synchronized
    fun begin(nightId: String, untilMs: Long, nowMs: Long): Report {
        val earlier = report(nightId)
        val report = if (earlier == null) {
            Report(nightId, startMs = nowMs, untilMs, missedMs = 0, aliveMs = nowMs)
        } else {
            val brokeOffMs = earlier.endMs ?: earlier.aliveMs
            earlier.copy(
                untilMs = untilMs,
                missedMs = earlier.missedMs + (nowMs - brokeOffMs).coerceAtLeast(0),
                aliveMs = nowMs,
                endMs = null,
                end = null,
            )
        }
        // The mark goes first: a report without one counts as stopped on purpose.
        ensureFolder(folderOf(nightId))
        write(wantedMark(nightId), ByteArray(0))
        save(report)
        activeNight = nightId
        return report
    }

    /** Ends the night that is being recorded. */
    @Synchronized
    fun finish(report: Report) {
        activeNight = null
        save(report)
    }

    @Synchronized
    fun save(report: Report) {
        val json = JSONObject()
            .put("nightId", report.nightId)
            .put("startMs", report.startMs)
            .put("untilMs", report.untilMs)
            .put("missedMs", report.missedMs)
            .put("aliveMs", report.aliveMs)
            .putOpt("endMs", report.endMs)
            .putOpt("end", report.end?.name)
        val night = folderOf(report.nightId)
        ensureFolder(night)
        val temporary = File(night, "$REPORT.new")
        write(temporary, json.toString().toByteArray())
        rename(temporary, File(night, REPORT))
    }

    @Synchronized
    fun report(nightId: String): Report? {
        val report = readReport(folderOf(nightId)) ?: return null
        if (report.end != null) return report
        // A stop counts from when it was asked for, not only once the microphone lets go.
        val goesOn = nightId == activeNight && wantedMark(nightId).exists()
        return if (goesOn) report else broken(report)
    }

    /**
     * Adds a sound. Its audio is kept if [keepAudio] is set and it fits into [maxClipBytes], for
     * which the oldest clips make room. Throws an [IOException] if storage is full.
     */
    @Synchronized
    fun add(nightId: String, sound: FoundSound, keepAudio: Boolean, maxClipBytes: Long) {
        try {
            write(nightId, sound, keepAudio, maxClipBytes)
        } catch (error: IOException) {
            // Nobody could see or delete audio that is left in there.
            unfinishedClip.delete()
            throw error
        }
    }

    private fun write(
        nightId: String,
        sound: FoundSound,
        keepAudio: Boolean,
        maxClipBytes: Long,
    ) {
        val id = UUID.randomUUID().toString()
        val wav = if (keepAudio && sound.audio.isNotEmpty()) WavFile.encode(sound.audio) else null
        val hasClip = wav != null && makeRoom(maxClipBytes - wav.size)
        // The clip appears last. The other way round, being stopped in between would leave a
        // recording that nobody can see.
        if (wav != null && hasClip) {
            ensureFolder(folder)
            write(unfinishedClip, wav)
        }
        val json = JSONObject()
            .put("id", id)
            .put("kind", sound.kind.name)
            .put("startMs", sound.startMs)
            .put("durationMs", sound.durationMs)
            .put("confidence", sound.confidence.toDouble())
        val night = folderOf(nightId)
        ensureFolder(night)
        // Starts with a line break too, in case an earlier line was cut off.
        write(File(night, SOUNDS), "\n$json\n".toByteArray(), append = true)
        if (hasClip) {
            ensureFolder(clipFolder)
            rename(unfinishedClip, clipFile(id))
        }
    }

    @Synchronized
    fun sounds(nightId: String): List<SoundMessage> {
        val file = File(folderOf(nightId), SOUNDS)
        if (!file.exists()) return emptyList()
        return file.readLines()
            .filter { it.isNotEmpty() }
            .mapNotNull { line -> readSound(nightId, line) }
            .sortedBy { it.startMs }
    }

    @Synchronized
    fun clipCount(nightId: String, kind: SoundKind): Int =
        sounds(nightId).count { it.kind == kind && it.clipPath != null }

    /** The clip of a sound, or null if there is none. */
    fun clip(soundId: String): File? {
        // An id is part of a file name, so it must not lead anywhere else.
        if (!ID.matches(soundId)) return null
        return clipFile(soundId).takeIf { it.isFile }
    }

    @Synchronized
    fun deleteClip(soundId: String) {
        clip(soundId)?.let(::delete)
    }

    @Synchronized
    fun deleteNight(nightId: String) {
        for (sound in sounds(nightId)) deleteClip(sound.id)
        deleteTree(folderOf(nightId))
    }

    @Synchronized
    fun deleteAll() {
        // The clips matter most, so they go first.
        deleteTree(clipFolder)
        deleteTree(folder)
    }

    /** Deletes the oldest clips until the rest fits into [bytes]. */
    private fun makeRoom(bytes: Long): Boolean {
        if (bytes < 0) return false
        val clips = clipFolder.listFiles().orEmpty()
            .map { Triple(it, it.lastModified(), it.length()) }
            .sortedBy { (_, modified, _) -> modified }
        var used = clips.sumOf { (_, _, size) -> size }
        for ((file, _, size) in clips) {
            if (used <= bytes) break
            delete(file)
            used -= size
        }
        return true
    }

    private fun readReport(night: File): Report? {
        val file = File(night, REPORT)
        if (!file.exists()) return null
        return try {
            val json = JSONObject(file.readText())
            Report(
                nightId = json.getString("nightId"),
                startMs = json.getLong("startMs"),
                untilMs = json.getLong("untilMs"),
                missedMs = json.getLong("missedMs"),
                aliveMs = json.getLong("aliveMs"),
                endMs = if (json.has("endMs")) json.getLong("endMs") else null,
                end = if (json.has("end")) RecordingEnd.valueOf(json.getString("end")) else null,
            )
        } catch (_: JSONException) {
            // A damaged file is as good as none. The next recording replaces it.
            null
        }
    }

    private fun readSound(nightId: String, line: String): SoundMessage? = try {
        val json = JSONObject(line)
        val id = json.getString("id")
        SoundMessage(
            id = id,
            nightId = nightId,
            kind = SoundKind.valueOf(json.getString("kind")),
            startMs = json.getLong("startMs"),
            durationMs = json.getLong("durationMs"),
            confidence = json.getDouble("confidence"),
            clipPath = clip(id)?.path,
        )
    } catch (_: JSONException) {
        // The phone turned off while this line was written.
        null
    }

    /** The app chooses the ids of nights, so they are not used as file names. */
    private fun folderOf(nightId: String) =
        File(nights, UUID.nameUUIDFromBytes(nightId.toByteArray()).toString())

    private fun wantedMark(nightId: String) = File(folderOf(nightId), "wanted")

    private fun clipFile(id: String) = File(clipFolder, "$id.wav")

    private fun write(file: File, bytes: ByteArray, append: Boolean = false) {
        FileOutputStream(file, append).use {
            it.write(bytes)
            it.fd.sync()
        }
    }

    private fun ensureFolder(folder: File) {
        if (!folder.isDirectory && !folder.mkdirs() && !folder.isDirectory) {
            throw IOException("Could not create a folder")
        }
    }

    private fun rename(from: File, to: File) {
        if (!from.renameTo(to)) throw IOException("Could not rename a file")
    }

    private fun delete(file: File) {
        if (!file.delete() && file.exists()) throw IOException("Could not delete a file")
    }

    /** Deletes as much as it can before it throws. */
    private fun deleteTree(file: File) {
        if (!file.deleteRecursively() && file.exists()) {
            throw IOException("Could not delete all files")
        }
    }

    companion object {
        /** How often an open report is saved while recording. */
        const val ALIVE_EVERY_MS = 60_000L

        private const val REPORT = "report.json"
        private const val SOUNDS = "sounds.jsonl"
        private val ID = Regex("[0-9a-f-]{36}")
    }
}
