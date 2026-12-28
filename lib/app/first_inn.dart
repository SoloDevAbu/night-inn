import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// Makes sure that there is an inn. Changes nothing if there is one already.
final firstInnProvider = FutureProvider<void>((ref) async {
  await ref
      .watch(innRepositoryProvider)
      .create(
        Inn.fresh(
          id: ref.watch(newIdProvider)(),
          name: 'Night Inn',
          seed: ref.watch(newSeedProvider)(),
        ),
      );
});
