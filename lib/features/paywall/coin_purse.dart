import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/balance/plus_perks.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/features/paywall/plus_providers.dart';

/// Pays the weekly coins of Night Inn Plus, once from every Monday on. Runs
/// from the start of the app.
final coinPurseProvider = Provider<void>((ref) {
  if (!ref.watch(plusProvider)) return;

  void pay() => unawaited(_pay(ref));
  final lifecycle = AppLifecycleListener(onResume: pay);
  ref.onDispose(lifecycle.dispose);
  pay();
});

Future<void> _pay(Ref ref) async {
  final wallet = ref.read(walletRepositoryProvider);
  final now = ref.read(clockProvider)();
  final today = ref.read(timeZoneProvider).dateAt(now);
  final monday = today.addDays(DateTime.monday - today.weekday);
  // Every new inn starts with an empty wallet, so it has to be there first.
  // After this, `ref` may be gone, because the plan can end at any time.
  if (await ref.read(innRepositoryProvider).load() == null) return;
  // The wallet refuses the same id twice.
  await wallet.pay(
    CoinEntry(
      id: 'plus-$monday',
      amount: PlusPerks.weeklyCoins,
      reason: CoinReason.gift,
      at: now,
    ),
  );
}
