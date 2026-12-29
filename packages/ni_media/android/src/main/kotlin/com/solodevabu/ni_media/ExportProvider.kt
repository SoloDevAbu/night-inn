package com.solodevabu.ni_media

import androidx.core.content.FileProvider

/** A class of its own, so that it cannot get in the way of the FileProvider of another plugin. */
class ExportProvider : FileProvider(R.xml.ni_media_exports)
