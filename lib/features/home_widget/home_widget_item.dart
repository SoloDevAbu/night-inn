import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home_widget/home_widget_strings.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/settings/settings.dart';

final homeWidgetItem = SettingsItem(
  section: SettingsSection.inn,
  builder: (_) => const HomeWidgetRow(),
);

/// Offers to put the inn on the home screen.
class HomeWidgetRow extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelListRow(
    title: HomeWidgetStrings.title,
    subtitle: HomeWidgetStrings.detail,
    trailing: const PixelIcon(PixelGlyph.right),
    onTap: () async {
      // The phone asks the user itself. Some launchers cannot.
      final isAsked = await ref.read(innWidgetProvider).requestPin();
      if (isAsked || !context.mounted) return;
      showPixelToast(
        context,
        HomeWidgetStrings.byHand,
        duration: const Duration(seconds: 8),
      );
    },
  );
}
