package com.solodevabu.ni_widget

import android.content.Context
import android.os.Build
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.unit.Dp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.appWidgetBackground
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.layout.ContentScale
import androidx.glance.layout.fillMaxSize
import kotlin.math.max
import kotlin.math.roundToInt

internal class InnGlanceWidget : GlanceAppWidget() {
    /** The picture is drawn to fit, so it needs the real size. */
    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val center = WidgetCenter.of(context)
        // Also how the widget gets going again after a restart of the phone.
        center.sync()
        provideContent {
            val scene by center.scene.collectAsState()
            scene?.let { InnPicture(it) }
        }
    }
}

@Composable
private fun InnPicture(scene: WidgetScene) {
    val context = LocalContext.current
    val size = LocalSize.current
    val picture =
        remember(scene, size) {
            fun px(dp: Dp) = max(1, (dp.value * context.resources.displayMetrics.density).roundToInt())
            WidgetPainter(context).paint(scene, px(size.width), px(size.height))
        }
    var modifier = GlanceModifier.fillMaxSize().appWidgetBackground()
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        modifier = modifier.cornerRadius(android.R.dimen.system_app_widget_background_radius)
    }
    context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
        modifier = modifier.clickable(actionStartActivity(it))
    }
    Image(
        provider = ImageProvider(picture),
        contentDescription = scene.label,
        contentScale = ContentScale.FillBounds,
        modifier = modifier,
    )
}
