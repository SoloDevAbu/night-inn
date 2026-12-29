import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/share/share_screen.dart';
import 'package:night_inn/features/share/share_strings.dart';

final shareRoute = GoRoute(
  path: 'share/:night',
  builder: (_, state) => ShareScreen(nightId: state.pathParameters['night']!),
);

String shareLocation(String nightId) =>
    '/share/${Uri.encodeComponent(nightId)}';

/// The part of the morning that offers to share it.
Widget shareMorningPart(NightRecord record) => record.result == null
    // Who came is not known yet.
    ? const SizedBox()
    : Builder(
        builder: (context) => PixelButton(
          label: ShareStrings.open,
          kind: PixelButtonKind.secondary,
          onPressed: () => context.push(shareLocation(record.night.id)),
        ),
      );
