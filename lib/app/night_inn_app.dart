import 'package:flutter/widgets.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/features/title/title_screen.dart';

class NightInnApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'Night Inn',
      color: NightPalette.skyTop,
      debugShowCheckedModeBanner: false,
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      home: const TitleScreen(),
    );
  }
}
