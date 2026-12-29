import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/friends/friends_loader.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_routes.dart';
import 'package:night_inn/features/friends/friends_strings.dart';
import 'package:night_inn/features/friends/person_dialog.dart';

/// People who are gone, so that leaving first protects nobody from a report.
class PastPeopleScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelScreen(
    title: FriendsStrings.pastTitle,
    child: FriendsGate(
      builder: (_) => ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          const PixelText(
            FriendsStrings.pastAbout,
            color: NightPalette.textMuted,
          ),
          const SizedBox(height: PixelMetrics.gap),
          ReplyView(
            value: ref.watch(pastPeopleProvider),
            builder: (people) => people.isEmpty
                ? const PixelText(FriendsStrings.nobodyPast)
                : PixelPanel(
                    child: Column(
                      children: [
                        for (final (index, person) in people.indexed) ...[
                          if (index > 0) const PixelDivider(),
                          PixelListRow(
                            title: person.name,
                            subtitle: person.innName,
                            trailing: const PixelIcon(PixelGlyph.right),
                            onTap: () => unawaited(
                              showPixelDialog<void>(
                                context: context,
                                builder: (_) => PersonDialog(
                                  id: person.id,
                                  name: person.name,
                                  detail: FriendsStrings.pastDetail,
                                  isFriend: false,
                                  screen: context,
                                  goTo: friendsLocation,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    ),
  );
}
