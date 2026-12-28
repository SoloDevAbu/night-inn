package com.solodevabu.ni_health

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Explains what Night Inn does with sleep data. It stays above the permission
 * screen of Health Connect, so that going back leads there and the question to the
 * user stays open.
 */
class PrivacyActivity : FlutterActivity() {
    /** Tells `main` in lib/main.dart to show only this page. */
    override fun getDartEntrypointArgs(): List<String> = listOf("health-privacy")

    /** Registers no plugins, because the page only shows text. */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) = Unit
}
