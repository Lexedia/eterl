import 'dart:typed_data';

import 'constants.dart';

/// Encodes values into the External Term Format.
final class Encoder {
  static const int defaultBufferSize = 128;

  static const int _maxCachedSize = 64 * 1024;

  /// An idle encoder whose buffer is reused by [pack].
  ///
  /// [pack] takes it out while encoding, so a reentrant call (for example from
  /// a map key's `toString`) gets a fresh encoder rather than corrupting it.
  static Encoder? _cached;

  Uint8List _buffer;
  ByteData _bytes;
  int _offset = 1;

  Encoder([int defaultBufferSize = Encoder.defaultBufferSize])
      : this._(Uint8List(defaultBufferSize < 16 ? 16 : defaultBufferSize));

  Encoder._(Uint8List buffer)
      : _buffer = buffer,
        _bytes = ByteData.sublistView(buffer) {
    buffer[0] = version;
  }

  static Uint8List pack(Object? value,
      [int defaultBufferSize = Encoder.defaultBufferSize]) {
    final encoder = _cached ?? Encoder(defaultBufferSize);
    _cached = null;

    try {
      if (encoder._buffer.length < defaultBufferSize) {
        encoder._grow(defaultBufferSize);
      }
      return encoder.encode(value);
    } finally {
      if (encoder._buffer.length <= _maxCachedSize) _cached = encoder;
    }
  }

  Uint8List encode(Object? value) {
    _offset = 1;
    _write(value);
    return _buffer.sublist(0, _offset);
  }

  @pragma('vm:prefer-inline')
  void _ensure(int size) {
    if (_offset + size > _buffer.length) _grow(_offset + size);
  }

  void _grow(int minCapacity) {
    var capacity = _buffer.length * 2;
    if (capacity < minCapacity) capacity = minCapacity;

    final buffer = Uint8List(capacity)..setRange(0, _offset, _buffer);
    _buffer = buffer;
    _bytes = ByteData.sublistView(buffer);
  }

  void _write(Object? value) {
    if (value == null) {
      // 'nil'
      _writeAtom(3, 0x6e, 0x69, 0x6c);
    } else if (value is String) {
      _writeString(value);
    } else if (value is int) {
      _writeInt(value);
    } else if (value is Map) {
      _writeMap(value);
    } else if (value is List) {
      _writeList(value);
    } else if (value is bool) {
      value
          ? _writeAtom(4, 0x74, 0x72, 0x75, 0x65) // 'true'
          : _writeAtom(5, 0x66, 0x61, 0x6c, 0x73, 0x65); // 'false'
    } else if (value is double) {
      _ensure(9);
      _buffer[_offset] = newFloatExt;
      _bytes.setFloat64(_offset + 1, value);
      _offset += 9;
    } else if (value is BigInt) {
      _writeBigInt(value);
    } else {
      throw ArgumentError.value(
          value, 'value', 'Cannot encode a ${value.runtimeType}');
    }
  }

  void _writeAtom(int length, int c0, int c1, int c2,
      [int c3 = 0, int c4 = 0]) {
    _ensure(2 + length);
    final b = _buffer;
    final o = _offset;
    b[o] = smallAtomUtf8Ext;
    b[o + 1] = length;
    b[o + 2] = c0;
    b[o + 3] = c1;
    b[o + 4] = c2;
    if (length > 3) b[o + 5] = c3;
    if (length > 4) b[o + 6] = c4;
    _offset = o + 2 + length;
  }

  void _writeHeader(int tag, int length) {
    _ensure(5);
    _buffer[_offset] = tag;
    _bytes.setUint32(_offset + 1, length);
    _offset += 5;
  }

  void _writeMap(Map<dynamic, dynamic> map) {
    _writeHeader(mapExt, map.length);

    map.forEach((key, value) {
      _writeString(key is String ? key : key.toString());
      _write(value);
    });
  }

  void _writeList(List<dynamic> list) {
    final length = list.length;
    if (length == 0) {
      _ensure(1);
      _buffer[_offset++] = nilExt;
      return;
    }

    _writeHeader(listExt, length);
    for (var i = 0; i < length; i++) {
      _write(list[i]);
    }

    _ensure(1);
    _buffer[_offset++] = nilExt;
  }

  void _writeString(String string) {
    final length = string.length;
    // UTF-8 needs at most 3 bytes per UTF-16 code unit.
    _ensure(5 + 3 * length);

    final b = _buffer;
    final start = _offset + 5;
    var o = start;
    var i = 0;

    for (; i < length; i++) {
      final c = string.codeUnitAt(i);
      if (c >= 0x80) break;
      b[o++] = c;
    }

    if (i < length) o = _writeUtf8(string, i, o);

    b[_offset] = binaryExt;
    _bytes.setUint32(_offset + 1, o - start);
    _offset = o;
  }

  int _writeUtf8(String string, int i, int o) {
    final b = _buffer;
    final length = string.length;

    for (; i < length; i++) {
      var c = string.codeUnitAt(i);

      if (c < 0x80) {
        b[o++] = c;
      } else if (c < 0x800) {
        b[o++] = 0xc0 | (c >> 6);
        b[o++] = 0x80 | (c & 0x3f);
      } else if ((c & 0xfc00) == 0xd800 &&
          i + 1 < length &&
          (string.codeUnitAt(i + 1) & 0xfc00) == 0xdc00) {
        c = 0x10000 + ((c & 0x3ff) << 10) + (string.codeUnitAt(++i) & 0x3ff);
        b[o++] = 0xf0 | (c >> 18);
        b[o++] = 0x80 | ((c >> 12) & 0x3f);
        b[o++] = 0x80 | ((c >> 6) & 0x3f);
        b[o++] = 0x80 | (c & 0x3f);
      } else {
        if ((c & 0xf800) == 0xd800) c = 0xfffd;
        b[o++] = 0xe0 | (c >> 12);
        b[o++] = 0x80 | ((c >> 6) & 0x3f);
        b[o++] = 0x80 | (c & 0x3f);
      }
    }

    return o;
  }

  void _writeInt(int value) {
    if (value >= 0 && value <= 0xff) {
      _ensure(2);
      _buffer[_offset] = smallIntegerExt;
      _buffer[_offset + 1] = value;
      _offset += 2;
    } else if (value >= -0x80000000 && value <= 0x7fffffff) {
      _ensure(5);
      _buffer[_offset] = integerExt;
      _bytes.setInt32(_offset + 1, value);
      _offset += 5;
    } else if (jsNumbers) {
      _writeBigInt(BigInt.from(value));
    } else {
      _writeSmallBig(value);
    }
  }

  void _writeSmallBig(int value) {
    _ensure(3 + 8);
    final b = _buffer;
    final start = _offset;
    b[start] = smallBigExt;
    b[start + 2] = value < 0 ? 1 : 0;

    var magnitude = value < 0 ? -value : value;
    var o = start + 3;
    while (magnitude != 0) {
      b[o++] = magnitude & 0xff;
      magnitude >>>= 8;
    }

    b[start + 1] = o - start - 3;
    _offset = o;
  }

  void _writeBigInt(BigInt value) {
    if (!jsNumbers && value.isValidInt) {
      _writeSmallBig(value.toInt());
      return;
    }

    final negative = value.isNegative;
    final magnitude = negative ? -value : value;
    final length = (magnitude.bitLength + 7) >> 3;

    _ensure(6 + length);
    final b = _buffer;
    var o = _offset;
    if (length < 256) {
      b[o] = smallBigExt;
      b[o + 1] = length;
      o += 2;
    } else {
      b[o] = largeBigExt;
      _bytes.setUint32(o + 1, length);
      o += 5;
    }
    b[o++] = negative ? 1 : 0;

    _writeMagnitude(magnitude, o, length);
    _offset = o + length;
  }

  // Splitting the value in halves takes O(n log n) time, where peeling off a
  // byte at a time takes O(n^2); it is also several times faster than going through a `toRadixString(16)` c:
  void _writeMagnitude(BigInt value, int offset, int length) {
    if (length <= bigIntLeafBytes) {
      var v = value.toInt();
      for (var i = offset; i < offset + length; i++) {
        _buffer[i] = v & 0xff;
        v >>= 8;
      }
      return;
    }

    final low = length >> 1;
    _writeMagnitude(value >> (low * 8), offset + low, length - low);
    _writeMagnitude(value.toUnsigned(low * 8), offset, low);
  }
}
