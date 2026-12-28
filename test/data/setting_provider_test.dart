import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/// A phone whose storage can be full.
base class _Phone extends InMemorySharedPreferencesAsync {
  new() : super.empty();

  bool isFull = false;

  @override
  Future<bool> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) async {
    if (isFull) throw PlatformException(code: 'full');
    return await super.setBool(key, value, options);
  }
}

void main() {
  late _Phone phone;
  setUp(() => SharedPreferencesAsyncPlatform.instance = phone = _Phone());

  /// A new start of the app on the same phone.
  Future<ProviderContainer> start() async {
    final container = ProviderContainer(
      overrides: [
        settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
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

  test('a value that could not be saved never shows up', () async {
    final provider = settingProvider('test.recording', false);
    final container = await start();
    phone.isFull = true;

    await expectLater(
      container.read(provider.notifier).set(true),
      throwsA(isA<PlatformException>()),
    );
    expect(container.read(provider), isFalse);
    container.invalidate(provider);
    expect(container.read(provider), isFalse);
  });

  test('refuses a type that cannot be saved', () async {
    final provider = settingProvider('test.date', DateTime.utc(2026));
    final container = await start();
    await expectLater(
      container.read(provider.notifier).set(DateTime.utc(2027)),
      throwsArgumentError,
    );
  });
}
