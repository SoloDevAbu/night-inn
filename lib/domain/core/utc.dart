/// Tells the current instant in UTC. Injected, so tests control time.
typedef UtcClock = DateTime Function();

/// Returns [value], or throws if it is a local time. Instants are kept in UTC
/// so that travel and daylight saving cannot change how long a night was.
DateTime requireUtc(DateTime value, String name) {
  if (!value.isUtc) throw ArgumentError.value(value, name, 'must be UTC');
  return value;
}
