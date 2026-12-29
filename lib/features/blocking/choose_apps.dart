import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/features/blocking/app_picker_screen.dart';
import 'package:night_inn/features/blocking/night_blocking.dart';
import 'package:night_inn/features/native/native.dart';

/// Lets the user choose which apps stay closed at night, in the phone's own
/// list where it has one. Completes when they are done.
Future<void> chooseAppsToBlock(BuildContext context, WidgetRef ref) async {
  final blocker = ref.read(appBlockerProvider);
  final chosen = ref.read(chosenAppsProvider.notifier);
  final before = ref.read(chosenAppsProvider);
  final blocking = ref.read(nightBlockingProvider.notifier);
  if (await blocker.usesSystemPicker()) {
    final picked = await blocker.pickApps(before.toSet());
    if (picked != null) await chosen.set(picked.toList());
  } else if (context.mounted) {
    // Apps may have been installed since.
    ref.invalidate(blockableAppsProvider);
    await context.push('/blocking/apps');
  }
  // Starts right away if the inn is open and nothing was chosen before.
  await blocking.sync();
}
