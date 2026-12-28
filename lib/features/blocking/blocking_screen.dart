import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/blocking/app_picker_screen.dart';
import 'package:night_inn/features/blocking/blocking_strings.dart';
import 'package:night_inn/features/blocking/emergency_unlock_button.dart';
import 'package:night_inn/features/blocking/night_blocking.dart';
import 'package:night_inn/features/native/native.dart';

/// What the user still has to allow. Asks again whenever they come back to the
/// app.
final FutureProvider<Set<BlockingPermission>> missingPermissionsProvider =
    FutureProvider.autoDispose<Set<BlockingPermission>>((ref) {
      final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
      ref.onDispose(lifecycle.dispose);
      return ref.watch(appBlockerProvider).missingPermissions();
    });

class BlockingScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(nightBlockingProvider);
    final chosen = ref.watch(chosenAppsProvider);
    final installed = ref.watch(blockableAppsProvider).value ?? const [];
    // Apps that are gone do not count. The list is empty if it is not known.
    final count = installed.isEmpty
        ? chosen.length
        : installed.where((app) => chosen.contains(app.id)).length;
    // Only worth asking for once there is something to block.
    final missing = count == 0
        ? const <BlockingPermission>{}
        : ref.watch(missingPermissionsProvider).value ?? const {};
    return PixelScreen(
      title: BlockingStrings.title,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          PixelPanel(
            title: BlockingStrings.tonight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PixelMetrics.gap,
              children: [
                PixelText(BlockingStrings.status(status)),
                if (status.canUnlock) const EmergencyUnlockButton(),
              ],
            ),
          ),
          const SizedBox(height: PixelMetrics.gap),
          PixelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PixelListRow(
                  title: BlockingStrings.apps,
                  subtitle: BlockingStrings.chosen(count),
                  trailing: const PixelIcon(PixelGlyph.right),
                  onTap: () => _chooseApps(context, ref),
                ),
                const PixelDivider(),
                PixelListRow(
                  title: BlockingStrings.attempts,
                  subtitle: BlockingStrings.attemptsDetail,
                  trailing: const PixelIcon(PixelGlyph.right),
                  onTap: () => context.push('/blocking/attempts'),
                ),
              ],
            ),
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: PixelMetrics.gap),
            PixelPanel(
              title: BlockingStrings.permissions,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, permission)
                      in BlockingPermission.values
                          .where(missing.contains)
                          .indexed) ...[
                    if (index > 0) const PixelDivider(),
                    PixelListRow(
                      title: BlockingStrings.permission(permission),
                      subtitle: BlockingStrings.permissionReason(permission),
                      trailing: const PixelIcon(PixelGlyph.right),
                      onTap: () => _request(context, ref, permission),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _chooseApps(BuildContext context, WidgetRef ref) async {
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

  Future<void> _request(
    BuildContext context,
    WidgetRef ref,
    BlockingPermission permission,
  ) async {
    final blocking = ref.read(nightBlockingProvider.notifier);
    final asked = await ref
        .read(appBlockerProvider)
        .requestPermission(permission);
    // A question in a dialog does not send the app to the background.
    await blocking.sync();
    if (!context.mounted) return;
    ref.invalidate(missingPermissionsProvider);
    if (!asked) {
      showPixelToast(context, BlockingStrings.permissionUnavailable);
    }
  }
}
