/// Base for immutable models that are equal when their contents are.
///
/// Has no `toString`, so private fields such as transcripts cannot end up in a
/// log by accident.
///
/// Subclasses hold only final fields and unmodifiable collections.
// The rule wants @immutable from package:meta, which is not a dependency.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
abstract class Value {
  const new();

  /// Every field that takes part in equality.
  List<Object?> get props;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Value &&
          other.runtimeType == runtimeType &&
          _equal(props, other.props);

  @override
  int get hashCode => Object.hash(runtimeType, _hash(props));
}

bool _equal(Object? a, Object? b) {
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_equal(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Set && b is Set) return a.length == b.length && a.containsAll(b);
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((key) => b.containsKey(key) && _equal(a[key], b[key]));
  }
  return a == b;
}

int _hash(Object? value) => switch (value) {
  List() => Object.hashAll(value.map(_hash)),
  Set() => Object.hashAllUnordered(value.map(_hash)),
  Map() => Object.hashAllUnordered(
    value.entries.map((entry) => Object.hash(entry.key, _hash(entry.value))),
  ),
  _ => value.hashCode,
};
