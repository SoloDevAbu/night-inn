import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/app/recovery/app_starter.dart';
import 'package:night_inn/app/recovery/recovery_strings.dart';
import 'package:night_inn/design/design.dart';

/// Says why the app cannot start and what the user can do. Also stands in for
/// the parts of the app that nobody can do without: the emergency unlock and
/// the button that stops the alarm.
class RecoveryScreen extends StatefulWidget {
  const new({
    required this.starter,
    required this.stuck,
    required this.onResult,
    super.key,
  });

  final AppStarter starter;
  final Stuck stuck;
  final void Function(StartResult result) onResult;

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  bool _isWorking = false;
  late bool _appsAreOpen = widget.stuck.appsAreOpen;
  AlarmPhase _alarm = AlarmPhase.none;
  late final AppLifecycleListener _lifecycle;

  AppStarter get _starter => widget.starter;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _lookAtAlarm);
    unawaited(_lookAtAlarm());
  }

  @override
  void didUpdateWidget(RecoveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stuck != oldWidget.stuck) {
      _appsAreOpen = widget.stuck.appsAreOpen;
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Asks once instead of listening. The phone tells only one listener at a
  /// time, and that has to be the app as soon as it starts.
  Future<void> _lookAtAlarm() async {
    try {
      final status = await _starter.alarm.statuses().first;
      if (mounted) setState(() => _alarm = status.phase);
    } on Object catch (error) {
      debugPrint('The alarm did not answer: ${error.runtimeType}');
    }
  }

  Future<void> _tell(Future<Object?> Function() alarm) async {
    try {
      await alarm();
    } on Object catch (error) {
      debugPrint('The alarm did not listen: ${error.runtimeType}');
      if (mounted) _toast(RecoveryStrings.failed);
    }
    await _lookAtAlarm();
  }

  Future<void> _unlock() async {
    try {
      await _starter.blocker.emergencyUnlock();
      if (mounted) setState(() => _appsAreOpen = true);
    } on Object catch (error) {
      debugPrint('The unlock failed: ${error.runtimeType}');
      if (mounted) _toast(RecoveryStrings.unlockFailed);
    }
  }

  void _toast(String text) =>
      showPixelToast(context, text, icon: PixelGlyph.warning);

  Future<void> _run(Future<StartResult> Function() start) async {
    if (_isWorking) return;
    setState(() => _isWorking = true);
    final result = await start();
    // Shown even if this screen is gone, or the new start would be lost.
    widget.onResult(result);
    if (!mounted) return;
    setState(() => _isWorking = false);
    if (result is Stuck) _toast(RecoveryStrings.failed);
  }

  Future<void> _ask({
    required String title,
    required String message,
    required String confirm,
    required Future<StartResult> Function() start,
  }) async {
    final confirmed = await showPixelConfirm(
      context: context,
      title: title,
      message: message,
      confirmLabel: confirm,
      isDanger: true,
    );
    if (confirmed && mounted) await _run(start);
  }

  List<Widget> _actions() {
    final Stuck(:problem, :copyMadeAt) = widget.stuck;
    PixelButton button(
      String label,
      VoidCallback onPressed, [
      PixelButtonKind kind = PixelButtonKind.primary,
    ]) => PixelButton(
      label: label,
      kind: kind,
      onPressed: _isWorking ? null : onPressed,
    );

    return [
      if (problem == StartProblem.keepsClosing) ...[
        button(
          RecoveryStrings.basics,
          () => _run(() => _starter.start(basicsOnly: true)),
        ),
        const PixelText(
          RecoveryStrings.basicsDetail,
          color: NightPalette.textMuted,
          textAlign: TextAlign.center,
        ),
        button(
          RecoveryStrings.startAll,
          () => _run(_starter.start),
          PixelButtonKind.secondary,
        ),
      ] else
        button(RecoveryStrings.tryAgain, () => _run(_starter.start)),
      if (problem == StartProblem.settings)
        button(
          RecoveryStrings.newSettings,
          () => _ask(
            title: RecoveryStrings.newSettingsTitle,
            message: RecoveryStrings.newSettingsMessage,
            confirm: RecoveryStrings.newSettingsConfirm,
            start: _starter.startNewSettings,
          ),
          PixelButtonKind.secondary,
        ),
      if (problem == StartProblem.innDamaged) ...[
        if (copyMadeAt != null)
          button(
            RecoveryStrings.bringBack(copyMadeAt.toLocal()),
            () => _ask(
              title: RecoveryStrings.bringBackTitle,
              message: RecoveryStrings.bringBackMessage,
              confirm: RecoveryStrings.bringBackConfirm,
              start: _starter.bringBackCopy,
            ),
            PixelButtonKind.secondary,
          ),
        button(
          RecoveryStrings.newInn,
          () => _ask(
            title: RecoveryStrings.newInnTitle,
            message: RecoveryStrings.newInnMessage(hasCopy: copyMadeAt != null),
            confirm: RecoveryStrings.newInnConfirm,
            start: _starter.startNewInn,
          ),
          PixelButtonKind.danger,
        ),
      ],
    ];
  }

  List<Widget> _meanwhile() => [
    PixelText(
      _appsAreOpen ? RecoveryStrings.appsOpen : RecoveryStrings.appsUnknown,
    ),
    if (!_appsAreOpen)
      PixelButton(
        label: RecoveryStrings.unlock,
        icon: PixelGlyph.lock,
        kind: PixelButtonKind.secondary,
        onPressed: _unlock,
      ),
    ...switch (_alarm) {
      AlarmPhase.none => const [],
      AlarmPhase.scheduled ||
      AlarmPhase.snoozed => const [PixelText(RecoveryStrings.alarmSet)],
      AlarmPhase.ringing => [
        const _Announced(RecoveryStrings.alarmRinging),
        PixelButton(
          label: RecoveryStrings.alarmStop,
          onPressed: () => _tell(_starter.alarm.stop),
        ),
        PixelButton(
          label: RecoveryStrings.alarmSnooze,
          kind: PixelButtonKind.secondary,
          onPressed: () => _tell(_starter.alarm.snooze),
        ),
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    final Stuck(:problem, :copyMadeAt) = widget.stuck;
    const gap = SizedBox(height: PixelMetrics.gap);
    return PixelScreen(
      title: RecoveryStrings.title(problem),
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          PixelPanel(
            child: _Announced(
              _isWorking
                  ? RecoveryStrings.working
                  : RecoveryStrings.message(
                      problem,
                      hasCopy: copyMadeAt != null,
                    ),
            ),
          ),
          for (final action in _actions()) ...[gap, action],
          gap,
          PixelPanel(
            title: RecoveryStrings.meanwhile,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PixelMetrics.gapSmall,
              children: _meanwhile(),
            ),
          ),
        ],
      ),
    );
  }
}

/// A text that changes or appears by itself, so a screen reader says it.
class _Announced extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Semantics(container: true, liveRegion: true, child: PixelText(text));
}
