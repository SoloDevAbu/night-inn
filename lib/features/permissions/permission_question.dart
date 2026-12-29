import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/permissions/permission_needs.dart';
import 'package:night_inn/features/permissions/permissions_strings.dart';

/// Asks for whatever the coming night still needs, one after the other, except
/// for what the user already said no to. The night starts whatever they answer.
Future<void> askBeforeNight(BuildContext context, WidgetRef ref) =>
    askForPermissions(context, ref, const {
      InnPermission.usageAccess,
      InnPermission.overlay,
      InnPermission.exactAlarms,
      InnPermission.microphone,
      InnPermission.notifications,
    });

/// Asks for those of [wanted] that a feature in use lacks.
///
/// Completes once everything is answered. Never throws, because nothing in the
/// app may depend on a permission. Calling it again meanwhile, such as with a
/// second tap, only waits for the questions that are already being asked.
Future<void> askForPermissions(
  BuildContext context,
  WidgetRef ref,
  Set<InnPermission> wanted,
) {
  final round = ref.read(_roundProvider);
  return round.running ??= _ask(
    context,
    ref,
    wanted,
  ).whenComplete(() => round.running = null);
}

final _roundProvider = Provider<_Round>((_) => _Round());

final class _Round {
  Future<void>? running;
}

Future<void> _ask(
  BuildContext context,
  WidgetRef ref,
  Set<InnPermission> wanted,
) async {
  final memory = ref.read(permissionMemoryProvider);
  for (final permission in InnPermission.values.where(wanted.contains)) {
    if (!context.mounted) return;
    final List<PermissionNeed> needs;
    try {
      // Each time, because one answer can allow several things at once.
      needs = await ref
          .read(permissionNeedsProvider.future)
          .timeout(const Duration(seconds: 3));
    } on Object catch (error, stack) {
      // The app reports a failed provider by itself, but not a slow phone.
      if (error is TimeoutException) reportPermissionFailure(error, stack);
      return;
    }
    final need = needs
        .where((need) => need.permission == permission && !need.isAllowed)
        .firstOrNull;
    if (need == null || memory.isDeclined(permission)) continue;
    if (!context.mounted) return;
    final isAllowed = await showPixelDialog<bool>(
      context: context,
      builder: (_) => PermissionQuestion(need),
    );
    if (!(isAllowed ?? false)) await memory.rememberNo(permission);
  }
}

/// Explains one permission before the phone asks for it. Closes by itself, with
/// true, as soon as it is allowed.
class PermissionQuestion extends ConsumerStatefulWidget {
  const new(this.need, {super.key});

  final PermissionNeed need;

  @override
  ConsumerState<PermissionQuestion> createState() => _PermissionQuestionState();
}

enum _Answer { none, asked, unavailable }

class _PermissionQuestionState extends ConsumerState<PermissionQuestion> {
  _Answer _answer = _Answer.none;
  bool _isWaiting = false;
  bool _isClosed = false;

  void _close({required bool isAllowed}) {
    if (_isClosed) return;
    _isClosed = true;
    Navigator.of(context).pop(isAllowed);
  }

  Future<void> _ask() async {
    setState(() => _isWaiting = true);
    var opened = false;
    try {
      opened = await ref
          .read(permissionAskerProvider)
          .request(widget.need.permission);
    } on Object catch (error, stack) {
      reportPermissionFailure(error, stack);
    }
    if (!mounted) return;
    setState(() {
      _isWaiting = false;
      _answer = opened ? _Answer.asked : _Answer.unavailable;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(permissionNeedsProvider, (_, needs) {
      final isMissing =
          needs.value?.any(
            (need) =>
                need.permission == widget.need.permission && !need.isAllowed,
          ) ??
          true;
      if (!needs.isLoading && !isMissing) _close(isAllowed: true);
    });
    final isUnavailable = _answer == _Answer.unavailable;
    return PixelDialog(
      title: PermissionsStrings.name(widget.need.permission),
      actions: [
        if (!isUnavailable)
          PixelButton(
            label: PermissionsStrings.allow,
            onPressed: _isWaiting ? null : _ask,
          ),
        PixelButton(
          label: isUnavailable
              ? PermissionsStrings.goOn
              : PermissionsStrings.notNow,
          kind: PixelButtonKind.secondary,
          onPressed: () => _close(isAllowed: false),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PixelMetrics.gap,
        children: [
          PixelText(PermissionsStrings.reason(widget.need)),
          if (!isUnavailable)
            PixelText(
              PermissionsStrings.howTo(widget.need.permission),
              color: NightPalette.textMuted,
            ),
          if (_answer != _Answer.none)
            Semantics(
              container: true,
              liveRegion: true,
              child: PixelText(
                isUnavailable
                    ? PermissionsStrings.unavailable
                    : PermissionsStrings.stillMissing,
                color: NightPalette.lamp,
              ),
            ),
        ],
      ),
    );
  }
}
