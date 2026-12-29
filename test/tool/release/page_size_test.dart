import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/release/page_size.dart';

typedef _Segment = ({int type, int flags, int begin, int size, int align});

const _load = 1;
const _relro = 0x6474e552;
const _readRun = 5;
const _readWrite = 6;

Uint8List _library(List<_Segment> segments) {
  final data = ByteData(64 + 56 * segments.length)
    ..setUint32(0, 0x7f454c46)
    ..setUint8(4, 2)
    ..setUint8(5, 1)
    ..setUint64(32, 64, Endian.little)
    ..setUint16(54, 56, Endian.little)
    ..setUint16(56, segments.length, Endian.little);
  for (final (index, segment) in segments.indexed) {
    final at = 64 + 56 * index;
    data
      ..setUint32(at, segment.type, Endian.little)
      ..setUint32(at + 4, segment.flags, Endian.little)
      ..setUint64(at + 16, segment.begin, Endian.little)
      ..setUint64(at + 40, segment.size, Endian.little)
      ..setUint64(at + 48, segment.align, Endian.little);
  }
  return data.buffer.asUint8List();
}

_Segment _code({int align = 0x4000}) =>
    (type: _load, flags: _readRun, begin: 0, size: 0xcfaf0, align: align);

_Segment _data(int begin, int size) =>
    (type: _load, flags: _readWrite, begin: begin, size: size, align: 0x4000);

_Segment _readOnly(int begin, int size) =>
    (type: _relro, flags: 4, begin: begin, size: size, align: 1);

/// The numbers are the examples from Google's guide on page sizes.
void main() {
  test('refuses libraries made for smaller pages', () {
    for (final align in [0, 1, 0x1000, 0x2000]) {
      final library = _library([_code(align: align)]);
      expect(pageSizeProblem(library), contains('16 KB'), reason: '$align');
    }
  });

  test('accepts libraries made for even larger pages', () {
    expect(pageSizeProblem(_library([_code(align: 0x10000)])), isNull);
  });

  test('refuses read-only data that shares its last page', () {
    final library = _library([
      _code(),
      _data(0xdfaf0, 0x4510),
      _readOnly(0xdfaf0, 0x1510),
    ]);
    expect(pageSizeProblem(library), contains('read-only'));
  });

  test('accepts read-only data that ends with a page', () {
    final library = _library([
      _code(),
      _data(0xdfaf0, 0x3510),
      _readOnly(0xdfaf0, 0x510),
    ]);
    expect(pageSizeProblem(library), isNull);
  });

  test('accepts read-only data with nothing behind it', () {
    final library = _library([
      _code(),
      _data(0x4680, 0x980),
      _readOnly(0x4680, 0x980),
    ]);
    expect(pageSizeProblem(library), isNull);
  });

  test('accepts a library without read-only data', () {
    expect(pageSizeProblem(_library([_code(), _data(0x4680, 0x1d8)])), isNull);
  });

  test('refuses what is no library', () {
    expect(pageSizeProblem(Uint8List(10)), isNotNull);
    expect(pageSizeProblem(Uint8List(100)), isNotNull);
    expect(pageSizeProblem(_library([])), isNotNull);
  });
}
