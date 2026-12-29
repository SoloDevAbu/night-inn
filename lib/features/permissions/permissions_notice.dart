import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/permissions/permission_needs.dart';
import 'package:night_inn/features/permissions/permissions_routes.dart';
import 'package:night_inn/features/permissions/permissions_strings.dart';

/// A row that says what will not work tonight for want of a permission, and
/// leads to where that can be changed. Nothing if all is well.
///
/// The alarm is left out, because `AlarmNotice` speaks for it.
class PermissionsNotice extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needs = ref.watch(permissionNeedsProvider).value ?? const [];
    final waiting = {
      for (final need in needs)
        if (need.isBlocking) ...need.requiredBy,
    }..remove(NightHelper.alarm);
    if (waiting.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelDivider(),
        PixelListRow(
          title: PermissionsStrings.noticeTitle,
          subtitle: PermissionsStrings.notice(waiting),
          leading: const PixelIcon(
            PixelGlyph.warning,
            color: NightPalette.action,
          ),
          trailing: const PixelIcon(PixelGlyph.right),
          onTap: () => context.push(permissionsLocation),
        ),
      ],
    );
  }
}
