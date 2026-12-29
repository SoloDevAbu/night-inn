import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/friends/friends_strings.dart';

/// The house rules that the user has agreed to, by [HouseRules.version]. 0
/// before the first time.
final NotifierProvider<SettingNotifier<int>, int> acceptedRulesProvider =
    settingProvider('friends.accepted_rules', 0);

/// What people agree to before others can see a name of theirs. Google Play
/// asks for that.
class HouseRules extends StatelessWidget {
  const new({super.key});

  /// Raise it when the rules change, and everyone is asked again.
  static const version = 1;

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: FriendsStrings.rulesTitle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelText(FriendsStrings.rulesIntro),
        for (final rule in FriendsStrings.rules) ...[
          const SizedBox(height: PixelMetrics.gapSmall),
          PixelText('- $rule'),
        ],
        const SizedBox(height: PixelMetrics.gapSmall),
        const PixelText(FriendsStrings.rulesEnd),
      ],
    ),
  );
}

/// To read them again.
class HouseRulesScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: FriendsStrings.rulesTitle,
    child: ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: const [HouseRules()],
    ),
  );
}

/// Stands in for everything that has to do with other people until the user has
/// agreed. The rest of the app works without that.
class HouseRulesQuestion extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: const EdgeInsets.all(PixelMetrics.gapSmall),
    children: [
      const HouseRules(),
      const SizedBox(height: PixelMetrics.gap),
      PixelButton(
        label: FriendsStrings.rulesYes,
        onPressed: () =>
            ref.read(acceptedRulesProvider.notifier).set(HouseRules.version),
      ),
    ],
  );
}
