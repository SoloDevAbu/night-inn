import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/health/health_strings.dart';

class HealthPrivacyScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: HealthStrings.privacy,
    child: ListView.separated(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      itemCount: HealthStrings.privacyParts.length,
      separatorBuilder: (_, _) => const SizedBox(height: PixelMetrics.gap),
      itemBuilder: (_, index) {
        final (title, text) = HealthStrings.privacyParts[index];
        return PixelPanel(title: title, child: PixelText(text));
      },
    ),
  );
}
