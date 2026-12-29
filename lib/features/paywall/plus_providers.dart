import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/paywall/fake_store.dart';
import 'package:night_inn/features/paywall/plus_store.dart';
import 'package:night_inn/features/paywall/revenuecat_store.dart';
import 'package:night_inn/features/paywall/store_keeper.dart';
import 'package:url_launcher/url_launcher.dart';

// Public client key, given to the build with --dart-define.
const _apiKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');

/// Null in a release without the key, where a purchase that is not real would
/// be a lie. Other builds then get a store that only pretends.
final plusStoreProvider = Provider<PlusStore?>((ref) {
  if (_apiKey.isNotEmpty) return RevenueCatStore(apiKey: _apiKey);
  if (kReleaseMode) return null;
  return FakeStore(now: ref.watch(clockProvider));
});

/// Whether the user has ever bought something, or tried to. Before that, the
/// store hears from the phone only while the user looks at the plans or the
/// decoration packs.
final NotifierProvider<SettingNotifier<bool>, bool> storeUsedProvider =
    settingProvider('store.used', false);

/// The user on our server who has everything that the phone's Google account
/// has bought. Empty before the first time.
final NotifierProvider<SettingNotifier<String>, String> storeUserProvider =
    settingProvider('store.user', '');

/// Keeps what the phone knows about purchases up to date. Runs from the start
/// of the app.
final storeKeeperProvider = Provider<StoreKeeper>(StoreKeeper.start);

/// Null until the store has answered once.
final entitlementsProvider = StreamProvider<Entitlements?>(
  (ref) => ref.watch(entitlementRepositoryProvider).watch(),
);

enum PlusState {
  off,
  on,

  /// The plan has run out, but without a connection nobody knows whether it was
  /// renewed. Plus stays on for a few days.
  unchecked,
}

final plusStateProvider = Provider<PlusState>((ref) {
  // A plan can run out while the app is in the background.
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);
  // Only the value, so that the first answer changes nothing for most users.
  final entitlements = ref.watch(
    entitlementsProvider.select((answer) => answer.value),
  );
  final now = ref.watch(clockProvider)();
  if (entitlements == null || !entitlements.isPremiumAt(now)) {
    return PlusState.off;
  }
  return now.isBefore(entitlements.subscription!.expiresAt)
      ? PlusState.on
      : PlusState.unchecked;
});

/// Whether the user has Night Inn Plus right now, also without a connection:
///
/// ```dart
/// if (ref.watch(plusProvider)) ...
/// ```
///
/// Sleeping, blocking, the alarm, repairs and everything that the user already
/// has must never depend on it.
final plusProvider = Provider<bool>(
  (ref) => ref.watch(plusStateProvider) != PlusState.off,
);

/// The plans on offer.
final FutureProvider<StoreReply<List<PlanOffer>>> plansProvider =
    FutureProvider.autoDispose<StoreReply<List<PlanOffer>>>(
      (ref) => ref.watch(storeKeeperProvider).loadPlans(),
    );

/// Opens a web address outside the app. False if nothing can.
final openLinkProvider = Provider<Future<bool> Function(Uri)>(
  (_) =>
      (address) => launchUrl(address, mode: LaunchMode.externalApplication),
);
