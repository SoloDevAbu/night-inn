package com.solodevabu.ni_widget

/** Refuses everything, so the app can tell the user instead of failing. */
internal class UnsupportedInnWidget : WidgetHostApi {
    override suspend fun update(content: InnWidgetContent) = WidgetUpdate.UNSUPPORTED

    override suspend fun canRequestPin() = false

    override suspend fun requestPin() = false
}
