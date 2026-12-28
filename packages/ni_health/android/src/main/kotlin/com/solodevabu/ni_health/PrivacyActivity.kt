package com.solodevabu.ni_health

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Explains what Night Inn does with sleep data. It stays above the permission
 * screen of Health Connect, so that going back leads there and the question to the
 * user stays open.
 */
class PrivacyActivity : FlutterActivity() {
    // Not in the manifest, because Android 14 opens this activity by its alias, and
    // Flutter would look for them there. Without them it starts the whole app.
    override fun getDartEntrypointFunctionName() = "healthPrivacyMain"

    override fun getDartEntrypointLibraryUri() =
        "package:night_inn/features/health/privacy_entry.dart"

    /** Registers no plugins, because the page only shows text. */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) = Unit
}
