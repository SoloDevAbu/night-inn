package com.solodevabu.ni_blocking

import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/** A moment on the clocks of the phone, and how much of the plan is used up. */
internal data class Heartbeat(
    val wallMs: Long,
    val elapsedMs: Long,
    val bootCount: Int,
    val usedMs: Long,
)

/**
 * Keeps the running plan and the events in the app's private storage, so that blocking goes on after
 * a restart. Not safe to use from several threads: [BlockingEngine] takes care of that.
 */
internal class BlockingStore(private val folder: File) {
    private val planFile = File(folder, "plan.json")
    private val heartbeatFile = File(folder, "heartbeat.json")
    private val eventsFile = File(folder, "events.jsonl")

    /** The saved plan, or null if there is none or it cannot be read. */
    fun readPlan(): PlanMessage? = readJson(planFile)?.let(::planFrom)

    fun writePlan(plan: PlanMessage) = replace(planFile, plan.toJson().toString())

    fun deletePlan() {
        heartbeatFile.delete()
        // An empty plan counts as none. It needs no space, so a full disk cannot keep apps blocked.
        if (planFile.exists() && !planFile.delete()) planFile.writeText("")
    }

    fun readHeartbeat(): Heartbeat? =
        readJson(heartbeatFile)?.let {
            try {
                Heartbeat(
                    it.getLong("wall"),
                    it.getLong("elapsed"),
                    it.getInt("boot"),
                    it.getLong("used"),
                )
            } catch (_: JSONException) {
                null
            }
        }

    fun writeHeartbeat(beat: Heartbeat) =
        replace(
            heartbeatFile,
            JSONObject()
                .put("wall", beat.wallMs)
                .put("elapsed", beat.elapsedMs)
                .put("boot", beat.bootCount)
                .put("used", beat.usedMs)
                .toString(),
        )

    /** In the order in which they were recorded. */
    fun readEvents(): List<EventMessage> {
        if (!eventsFile.exists()) return emptyList()
        // A line that was cut off when the phone lost power is left out.
        return eventsFile.readLines().filter(String::isNotBlank).mapNotNull(::eventFrom)
    }

    fun addEvent(event: EventMessage) {
        folder.mkdirs()
        FileOutputStream(eventsFile, true).use {
            // The line break comes first, so a line that was cut off spoils only itself.
            it.write("\n${event.toJson()}".toByteArray())
            it.fd.sync()
        }
    }

    fun writeEvents(events: List<EventMessage>) {
        if (events.isEmpty()) {
            if (eventsFile.exists() && !eventsFile.delete()) eventsFile.writeText("")
        } else {
            replace(eventsFile, events.joinToString("") { "\n${it.toJson()}" })
        }
    }

    private fun readJson(file: File): JSONObject? =
        try {
            if (file.exists()) JSONObject(file.readText()) else null
        } catch (_: JSONException) {
            null
        } catch (_: IOException) {
            null
        }

    /** Leaves either the old or the new content, even if the phone loses power halfway. */
    private fun replace(file: File, content: String) {
        folder.mkdirs()
        val next = File(folder, "${file.name}.new")
        FileOutputStream(next).use {
            it.write(content.toByteArray())
            it.fd.sync()
        }
        if (!next.renameTo(file)) throw IOException("Could not save ${file.name}")
    }
}

private fun PlanMessage.toJson() =
    JSONObject()
        .put("night", nightId)
        .put("apps", JSONArray(appIds))
        .put("until", untilMs)
        .put(
            "screen",
            JSONObject()
                .put("title", screen.title)
                .put("message", screen.message)
                .put("close", screen.closeLabel)
                .put("unlock", screen.unlockLabel)
                .putOpt("image", screen.imageAsset),
        )
        .put(
            "notice",
            JSONObject()
                .put("title", notice.title)
                .put("message", notice.message)
                .put("action", notice.actionLabel),
        )

private fun planFrom(json: JSONObject): PlanMessage? =
    try {
        val apps = json.getJSONArray("apps")
        val screen = json.getJSONObject("screen")
        val notice = json.getJSONObject("notice")
        PlanMessage(
            nightId = json.getString("night"),
            appIds = List(apps.length(), apps::getString),
            untilMs = json.getLong("until"),
            screen =
                BlockScreen(
                    title = screen.getString("title"),
                    message = screen.getString("message"),
                    closeLabel = screen.getString("close"),
                    unlockLabel = screen.getString("unlock"),
                    imageAsset = if (screen.has("image")) screen.getString("image") else null,
                ),
            notice =
                BlockingNotice(
                    title = notice.getString("title"),
                    message = notice.getString("message"),
                    actionLabel = notice.getString("action"),
                ),
        )
    } catch (_: JSONException) {
        null
    }

private fun EventMessage.toJson() =
    JSONObject()
        .put("id", id)
        .put("night", nightId)
        .put("at", atMs)
        .put("kind", kind.name)
        .putOpt("app", appId)

private fun eventFrom(line: String): EventMessage? =
    try {
        val json = JSONObject(line)
        EventMessage(
            id = json.getString("id"),
            nightId = json.getString("night"),
            atMs = json.getLong("at"),
            kind = BlockingEventKind.valueOf(json.getString("kind")),
            appId = if (json.has("app")) json.getString("app") else null,
        )
    } catch (_: JSONException) {
        null
    } catch (_: IllegalArgumentException) {
        null
    }
