import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/paywall/paywall_strings.dart';

/// Something that Night Inn Plus adds, as the paywall lists it. A feature adds
/// its own to the registry once it really depends on `plusProvider`, so that
/// the paywall never promises anything else.
final class PlusPerk {
  const new({required this.icon, required this.title, required this.detail});

  final PixelGlyph icon;
  final String title;
  final String detail;
}

const coinPursePerk = PlusPerk(
  icon: PixelGlyph.coin,
  title: PaywallStrings.purse,
  detail: PaywallStrings.purseDetail,
);
