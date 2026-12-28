import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  /// A new start of the app on the same phone.
  Future<ProviderContainer> start() async {
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(
          await SharedPreferencesWithCache.create(
            cacheOptions: const SharedPreferencesWithCacheOptions(),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> check<T extends Object>(T defaultValue, T other) async {
    final provider = settingProvider('test.$T', defaultValue);
    final first = await start();
    expect(first.read(provider), defaultValue);

    await first.read(provider.notifier).set(other);
    expect(first.read(provider), other);
    expect((await start()).read(provider), other);
  }

  test('every type is kept over a restart', () async {
    await check(false, true);
    await check(1, 2);
    await check(0.5, 0.75);
    await check('rain', 'fire');
    await check(const <String>[], ['a', 'b']);
  });

  test('refuses a type that cannot be saved', () async {
    final container = await start();
    expect(
      () => container.read(settingProvider('test.date', DateTime.utc(2026))),
      throwsA(isA<Object>()),
    );
  });
}
