package com.solodevabu.ni_widget

/** What the widget shows, now and later, together with the pictures. */
internal class WidgetPlan(
    val entries: List<EntryMessage>,
    val pictures: Map<String, InnWidgetPicture>,
) {
    /** What to show at [nowMs]. The first entry also counts before its time. */
    fun at(nowMs: Long): InnWidgetContent =
        (entries.lastOrNull { it.fromMs <= nowMs } ?: entries.first()).content

    /** When something else is to be shown. Null once the last entry shows. */
    fun nextChangeMs(nowMs: Long): Long? =
        entries.drop(1).firstOrNull { it.fromMs > nowMs }?.fromMs
}
