import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/features/challenges/challenges_strings.dart';

/// The goal of a week, and how far the group has come.
class ChallengeView extends StatelessWidget {
  const new(this.challenge, {super.key});

  final Challenge challenge;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PixelText(ChallengesStrings.goal(challenge.kind, challenge.target)),
      const SizedBox(height: PixelMetrics.gapSmall),
      PixelProgressBar(
        value: challenge.isWon ? 1 : challenge.total / challenge.target,
        semanticLabel: ChallengesStrings.progress(challenge),
        color: challenge.isWon ? NightPalette.good : NightPalette.lamp,
      ),
      const SizedBox(height: PixelMetrics.gapSmall),
      ExcludeSemantics(
        child: PixelText(
          ChallengesStrings.progress(challenge),
          color: NightPalette.textMuted,
        ),
      ),
    ],
  );
}
