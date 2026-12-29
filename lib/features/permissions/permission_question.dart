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
/// app may depend on a permission.
Future<void> askForPermissions(
  BuildContext context,
  WidgetRef ref,
  Set<InnPermission> wanted,
) async {
  final asker = ref.read(permissionAskerProvider);
  final List<PermissionNeed> needs;
  try {
    // The user may have changed a feature a moment ago.
    needs = await ref
        .read(permissionNeedsProvider.future)
        .timeout(const Duration(seconds: 3));
  } on Object catch (error, stack) {
    // The app reports a failed provider by itself, but not a slow phone.
    if (error is TimeoutException) _report(error, stack);
    return;
  }
  for (final need in needs) {
    final permission = need.permission;
    if (need.isAllowed ||
        !wanted.contains(permission) ||
        asker.isDeclined(permission)) {
      continue;
    }
    if (!context.mounted) return;
    final isAllowed = await showPixelDialog<bool>(
      context: context,
      builder: (_) => PermissionQuestion(permission),
    );
    try {
      await asker.remember(permission, declined: !(isAllowed ?? false));
    } on Object catch (error, stack) {
      // Then the question comes once more, which is no reason to stop here.
      _report(error, stack);
    }
  }
}

void _report(Object error, StackTrace stack) => FlutterError.reportError(
  FlutterErrorDetails(
    exception: error,
    stack: stack,
    library: 'night_inn',
    context: ErrorDescription('while asking for a permission'),
  ),
);

/// Explains one permission before the phone asks for it. Closes by itself, with
/// true, as soon as it is allowed.
class PermissionQuestion extends ConsumerStatefulWidget {
  const new(this.permission, {super.key});

  final InnPermission permission;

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
          .request(widget.permission);
    } on Object catch (error, stack) {
      _report(error, stack);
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
            (need) => need.permission == widget.permission && !need.isAllowed,
          ) ??
          true;
      if (!needs.isLoading && !isMissing) _close(isAllowed: true);
    });
    final isUnavailable = _answer == _Answer.unavailable;
    return PixelDialog(
      title: PermissionsStrings.name(widget.permission),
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
          PixelText(PermissionsStrings.reason(widget.permission)),
          Semantics(
            liveRegion: _answer != _Answer.none,
            child: PixelText(
              switch (_answer) {
                _Answer.none => PermissionsStrings.howTo(widget.permission),
                _Answer.asked => PermissionsStrings.stillMissing,
                _Answer.unavailable => PermissionsStrings.unavailable,
              },
              color: _answer == _Answer.none
                  ? NightPalette.textMuted
                  : NightPalette.lamp,
            ),
          ),
        ],
      ),
    );
  }
}
