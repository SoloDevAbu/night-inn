import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/permissions/permission_needs.dart';
import 'package:night_inn/features/permissions/permission_question.dart';
import 'package:night_inn/features/permissions/permissions_strings.dart';

/// Every permission that the features in use ask for, and what it is for.
class PermissionsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PixelScreen(
      title: PermissionsStrings.title,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          const PixelText(PermissionsStrings.intro),
          const SizedBox(height: PixelMetrics.gap),
          PixelPanel(
            padding: const EdgeInsets.all(PixelMetrics.gapSmall),
            child: switch (ref.watch(permissionNeedsProvider)) {
              AsyncValue(value: final needs?) when needs.isEmpty =>
                const PixelText(PermissionsStrings.nothing),
              AsyncValue(value: final needs?) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, need) in needs.indexed) ...[
                    if (index > 0) const PixelDivider(),
                    _PermissionRow(need),
                  ],
                ],
              ),
              AsyncError() => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PixelMetrics.gap,
                children: [
                  const PixelText(PermissionsStrings.failed),
                  PixelButton(
                    label: PermissionsStrings.tryAgain,
                    onPressed: () => ref.invalidate(permissionNeedsProvider),
                  ),
                ],
              ),
              _ => const PixelText(PermissionsStrings.loading),
            },
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const new(this.need);

  final PermissionNeed need;

  @override
  Widget build(BuildContext context) => PixelListRow(
    title: PermissionsStrings.name(need.permission),
    subtitle: PermissionsStrings.reason(need),
    leading: Semantics(
      label: need.isAllowed
          ? PermissionsStrings.allowed
          : PermissionsStrings.notAllowed,
      child: need.isAllowed
          ? const PixelIcon(PixelGlyph.check, color: NightPalette.good)
          : const PixelIcon(PixelGlyph.warning, color: NightPalette.action),
    ),
    trailing: need.isAllowed ? null : const PixelIcon(PixelGlyph.right),
    onTap: need.isAllowed
        ? null
        : () => showPixelDialog<bool>(
            context: context,
            // A no is not remembered, because the user came here themselves.
            builder: (_) => PermissionQuestion(need),
          ),
  );
}
