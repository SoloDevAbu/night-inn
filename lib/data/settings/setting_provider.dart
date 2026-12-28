import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Set at startup.
final preferencesProvider = Provider<SharedPreferencesWithCache>(
  (_) => throw StateError('Override preferencesProvider'),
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

  SharedPreferencesWithCache get _preferences => ref.read(preferencesProvider);

  @override
  T build() {
    final preferences = ref.watch(preferencesProvider);
    final saved = switch (_defaultValue) {
      bool() => preferences.getBool(_key),
      int() => preferences.getInt(_key),
      double() => preferences.getDouble(_key),
      String() => preferences.getString(_key),
      List<String>() => preferences.getStringList(_key),
      _ => throw ArgumentError('$_key has a type that cannot be saved'),
    };
    return (saved ?? _defaultValue) as T;
  }

  /// Saves [value], then shows it. Throws if the phone could not save it.
  Future<void> set(T value) async {
    await switch (value) {
      final bool value => _preferences.setBool(_key, value),
      final int value => _preferences.setInt(_key, value),
      final double value => _preferences.setDouble(_key, value),
      final String value => _preferences.setString(_key, value),
      final List<String> value => _preferences.setStringList(_key, value),
      _ => throw ArgumentError('$_key has a type that cannot be saved'),
    };
    if (ref.mounted) state = value;
  }
}
