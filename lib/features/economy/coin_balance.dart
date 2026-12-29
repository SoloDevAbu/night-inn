import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/features/economy/economy_strings.dart';

/// How many coins the user has.
class CoinBalance extends StatelessWidget {
  const new(this.wallet, {super.key});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const PixelIcon(PixelGlyph.coin, color: NightPalette.lamp),
      const SizedBox(width: PixelMetrics.gapSmall),
      Flexible(
        child: PixelText(
          EconomyStrings.coins(wallet.coins),
          style: PixelTextStyle.title,
        ),
      ),
    ],
  );
}

/// A button that costs [price]. Without enough coins it is off and says how
/// many are missing. A null [onPressed] turns it off for another reason.
class PriceButton extends StatelessWidget {
  const new({
    required this.label,
    required this.price,
    required this.wallet,
    required this.onPressed,
    super.key,
    this.place,
  });

  final String label;

  /// Read out before the label, where several buttons say the same.
  final String? place;
  final int price;
  final Wallet wallet;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final missing = price - wallet.coins;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelButton(
          label: label,
          semanticLabel: switch (place) {
            null => null,
            final place => DesignStrings.partOf(place, label),
          },
          icon: PixelGlyph.coin,
          onPressed: missing > 0 ? null : onPressed,
        ),
        if (missing > 0)
          Padding(
            padding: const EdgeInsets.only(top: PixelMetrics.gapSmall),
            child: PixelText(
              EconomyStrings.missing(missing),
              color: NightPalette.textMuted,
            ),
          ),
      ],
    );
  }
}
