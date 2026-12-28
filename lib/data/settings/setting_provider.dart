import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/settings/settings_store.dart';

export 'package:night_inn/data/settings/settings_store.dart';

/// Set at startup.
final settingsStoreProvider = Provider<SettingsStore>(
  (_) => throw StateError('Override settingsStoreProvider'),
);

/// A choice that is kept on this phone, such as
///
/// ```dart
/// final snoozeProvider = settingProvider('alarm.snooze', true);
/// ```
///
/// [T] is bool, int, double, String or `List<String>`. Never rename [key] or
/// give it another type, because phones already have values under it. What
/// belongs to the game goes in the database instead.
NotifierProvider<SettingNotifier<T>, T> settingProvider<T extends Object>(
  String key,
  T defaultValue,
) => NotifierProvider(() => SettingNotifier(key, defaultValue));

final class SettingNotifier<T extends Object> extends Notifier<T> {
  new(this._key, this._defaultValue);

  final String _key;
  final T _defaultValue;

  @override
  T build() => switch (ref.watch(settingsStoreProvider).read(_key)) {
    null => _defaultValue,
    // The phone returns a list without the type of its items.
    final List<Object?> list => List<String>.unmodifiable(list) as T,
    final value => value as T,
  };

  /// Saves [value], then shows it. Throws if the phone could not save it.
  Future<void> set(T value) async {
    await ref.read(settingsStoreProvider).write(_key, value);
    if (ref.mounted) state = value;
  }
}
