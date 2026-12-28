import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/guest/guest.dart';

/// A guest's picture, or only its outline if the user has not met them.
class GuestPortrait extends StatelessWidget {
  const new({
    required this.sheet,
    required this.guest,
    required this.met,
    super.key,
    this.scale = 1,
    this.semanticLabel,
  });

  final PixelSpriteSheet sheet;
  final Guest guest;
  final bool met;
  final int scale;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final sprite = PixelSprite(
      sheet: sheet,
      name: '${guest.id}_idle',
      scale: scale,
      semanticLabel: semanticLabel,
    );
    if (met) return sprite;
    // Holds still, so that the movement gives nothing away.
    return TickerMode(
      enabled: false,
      child: ColorFiltered(
        colorFilter: const ColorFilter.mode(
          NightPalette.panelLight,
          BlendMode.srcIn,
        ),
        child: sprite,
      ),
    );
  }
}

/// One lit star for a common guest, up to five for a legendary one. The word
/// for the rarity always stands next to it.
class RarityStars extends StatelessWidget {
  const new(this.rarity, {super.key});

  static const _star = PixelGlyph([
    '...#...',
    '...#...',
    '#######',
    '.#####.',
    '..###..',
    '.##.##.',
    '.#...#.',
  ]);

  final Rarity rarity;

  @override
  Widget build(BuildContext context) {
    final gap = PixelMetrics.unitOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final step in Rarity.values) ...[
          if (step.index > 0) SizedBox(width: gap),
          PixelIcon(
            _star,
            color: step.index <= rarity.index
                ? NightPalette.lamp
                : NightPalette.panelLight,
          ),
        ],
      ],
    );
  }
}
