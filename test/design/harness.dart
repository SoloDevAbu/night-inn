import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

/// Pumps [child] in an app like the real one, which has no Material widgets.
Future<void> pumpDesign(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(360, 640),
  double textScale = 1,
  double pixelRatio = 2,
  bool use24Hour = false,
}) async {
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.physicalSize = size * pixelRatio;
  tester.platformDispatcher
    // Text scale goes last: only that setter tells the app about a change.
    ..alwaysUse24HourFormatTestValue = use24Hour
    ..textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    WidgetsApp(
      color: NightPalette.skyTop,
      debugShowCheckedModeBanner: false,
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      home: ColoredBox(
        color: NightPalette.skyTop,
        child: Padding(
          padding: const EdgeInsets.all(PixelMetrics.gap),
          child: Align(alignment: Alignment.topCenter, child: child),
        ),
      ),
    ),
  );
}
