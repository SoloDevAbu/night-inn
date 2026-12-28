import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/blocking/blocking_strings.dart';
import 'package:night_inn/features/blocking/night_blocking.dart';

/// Opens every blocked app after one question. Takes no space while nothing is
/// blocked.
class EmergencyUnlockButton extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(nightBlockingProvider) != NightBlocking.on) {
      return const SizedBox.shrink();
    }
    return PixelButton(
      label: BlockingStrings.unlock,
      icon: PixelGlyph.lock,
      kind: PixelButtonKind.secondary,
      onPressed: () => _unlock(context, ref),
    );
  }

  Future<void> _unlock(BuildContext context, WidgetRef ref) async {
    // Read now, because this button may be gone when the dialog closes.
    final blocking = ref.read(nightBlockingProvider.notifier);
    final confirmed = await showPixelConfirm(
      context: context,
      title: BlockingStrings.unlockTitle,
      message: BlockingStrings.unlockMessage,
      confirmLabel: BlockingStrings.unlockConfirm,
      cancelLabel: BlockingStrings.unlockCancel,
    );
    if (!confirmed) return;
    try {
      await blocking.emergencyUnlock();
    } on Exception {
      if (!context.mounted) return;
      showPixelToast(
        context,
        BlockingStrings.unlockFailed,
        icon: PixelGlyph.warning,
      );
    }
  }
}
