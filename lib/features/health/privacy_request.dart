import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/features/health/app_resumed.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/native/native.dart';

/// Explains what happens to the data when the user asks on the permission
/// screen of Health Connect, which opens the app for it.
final healthPrivacyRequestProvider = FutureProvider<void>((ref) async {
  ref.watch(appResumedProvider);
  final asked = await ref.watch(sleepHealthProvider).takePrivacyRequest();
  if (asked) ref.read(routerProvider).go('/health/privacy');
});
