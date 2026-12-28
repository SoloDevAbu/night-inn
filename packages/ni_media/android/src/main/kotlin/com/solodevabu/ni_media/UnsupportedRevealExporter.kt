package com.solodevabu.ni_media

/** Refuses everything, so the app can tell the user instead of failing. */
internal class UnsupportedRevealExporter : MediaHostApi {
    override suspend fun beginVideo(format: VideoFormat, audio: List<CueMessage>) =
        ExportProblem.UNSUPPORTED

    override suspend fun addFrame(rgba: ByteArray) = ExportProblem.UNSUPPORTED

    override suspend fun finishVideo() = ExportMessage(problem = ExportProblem.UNSUPPORTED)

    override suspend fun cancelVideo() = Unit

    override suspend fun exportImage(png: ByteArray) =
        ExportMessage(problem = ExportProblem.UNSUPPORTED)

    override suspend fun share(path: String, mimeType: String) = false

    override suspend fun deleteExports() = Unit
}
