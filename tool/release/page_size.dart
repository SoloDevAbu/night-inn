import 'dart:typed_data';

const int _pageSize = 16 * 1024;
const _load = 1;
const _relro = 0x6474e552;
const _writable = 2;

/// Why the 64-bit library [bytes] would not run on a phone with memory pages of
/// 16 KB, or null if it does. Google Play refuses such libraries.
/// https://developer.android.com/guide/practices/page-sizes
String? pageSizeProblem(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  if (bytes.length < 64 ||
      data.getUint32(0) != 0x7f454c46 ||
      bytes[4] != 2 ||
      bytes[5] != 1) {
    return 'is not a 64-bit library';
  }
  int read(int offset) => data.getUint64(offset, Endian.little);

  final start = read(32);
  final size = data.getUint16(54, Endian.little);
  final count = data.getUint16(56, Endian.little);
  final segments = [
    for (var i = 0; i < count; i++)
      (
        type: data.getUint32(start + i * size, Endian.little),
        flags: data.getUint32(start + i * size + 4, Endian.little),
        begin: read(start + i * size + 16),
        end: read(start + i * size + 16) + read(start + i * size + 40),
        align: read(start + i * size + 48),
      ),
  ];

  final loads = segments.where((segment) => segment.type == _load).toList();
  if (loads.isEmpty) return 'has nothing to load';
  if (loads.any((segment) => segment.align % _pageSize != 0)) {
    return 'is not aligned to 16 KB';
  }
  // Android makes this part read-only in whole pages. What the library writes
  // to later must not be on the last of them.
  for (final relro in segments.where((segment) => segment.type == _relro)) {
    if (relro.end % _pageSize == 0) continue;
    final sharesPage = loads.any(
      (load) =>
          load.flags & _writable != 0 &&
          load.begin <= relro.begin &&
          load.end > relro.end,
    );
    if (sharesPage) return 'has read-only data that ends within a 16 KB page';
  }
  return null;
}
