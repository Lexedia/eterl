import 'dart:convert';
import 'dart:typed_data';

import 'constants.dart';

/// Decodes a single term from a buffer in the External Term Format.
final class Decoder {
  final Uint8List _buffer;
  final ByteData _bytes;
  int _offset = 1;

  Decoder(Uint8List buffer)
      : _buffer = buffer,
        _bytes = ByteData.sublistView(buffer) {
    final bufferVersion = buffer[0];

    if (bufferVersion != version) {
      throw FormatException('The version is unsupported '
          '(found: $bufferVersion, required: $version)');
    }
  }

  int _read16() {
    final value = _bytes.getUint16(_offset);
    _offset += 2;
    return value;
  }

  int _read32() {
    final value = _bytes.getUint32(_offset);
    _offset += 4;
    return value;
  }

  int _skip(int length) {
    final start = _offset;
    final end = start + length;
    if (end > _buffer.length) {
      throw RangeError.range(end, start, _buffer.length, 'length');
    }
    _offset = end;
    return start;
  }

  Object? decode() {
    final tag = _buffer[_offset++];

    switch (tag) {
      case smallIntegerExt:
        return _buffer[_offset++];
      case integerExt:
        final value = _bytes.getInt32(_offset);
        _offset += 4;
        return value;
      case binaryExt:
        final length = _read32();
        final start = _skip(length);
        return utf8.decoder.convert(_buffer, start, _offset);
      case mapExt:
        return _decodeMap(_read32());
      case listExt:
        final list = _decodeElements(_read32());
        final tail = _buffer[_offset++];
        if (tail != nilExt) {
          throw FormatException(
              'Improper lists are not supported (tail tag: $tail)',
              _buffer,
              _offset - 1);
        }
        return list;
      case nilExt:
        return <dynamic>[];
      case smallAtomUtf8Ext:
        return _decodeAtom(_buffer[_offset++], true);
      case atomUtf8Ext:
        return _decodeAtom(_read16(), true);
      case smallAtomExt:
        return _decodeAtom(_buffer[_offset++], false);
      case atomExt:
        return _decodeAtom(_read16(), false);
      case newFloatExt:
        final value = _bytes.getFloat64(_offset);
        _offset += 8;
        return value;
      case smallBigExt:
        return _decodeBig(_buffer[_offset++], true);
      case largeBigExt:
        return _decodeBig(_read32(), false);
      case smallTupleExt:
        return _decodeElements(_buffer[_offset++]);
      case largeTupleExt:
        return _decodeElements(_read32());
      case stringExt:
        final length = _read16();
        final start = _skip(length);
        return _buffer.sublist(start, _offset);
      case floatExt:
        final start = _skip(31);
        var end = start;
        while (end < _offset && _buffer[end] != 0) {
          end++;
        }
        return double.parse(String.fromCharCodes(_buffer, start, end));
      default:
        throw FormatException('Unsupported tag ($tag)', _buffer, _offset - 1);
    }
  }

  Map<String, dynamic> _decodeMap(int length) {
    final map = <String, dynamic>{};

    for (var i = 0; i < length; i++) {
      map[_decodeKey()] = decode();
    }

    return map;
  }

  static const _keyCacheSize = 512;
  static const _maxCachedKeyLength = 32;

  /// Recently decoded ASCII map keys, indexed by a hash of their bytes.
  ///
  /// Payloads repeat the same keys constantly, so reusing their strings saves
  /// decoding and allocating them, and their hash codes are already computed.
  static final _keyCache = List<String?>.filled(_keyCacheSize, null);

  String _decodeKey() {
    final b = _buffer;
    final tag = b[_offset];
    if (tag != binaryExt && tag != smallAtomUtf8Ext) {
      final key = decode();
      return key is String ? key : key.toString();
    }

    _offset++;
    final length = tag == binaryExt ? _read32() : b[_offset++];
    final start = _skip(length);
    final end = _offset;

    if (tag == smallAtomUtf8Ext) {
      if (length == 3 &&
          b[start] == 0x6e &&
          b[start + 1] == 0x69 &&
          b[start + 2] == 0x6c) {
        return 'null';
      }
    }

    if (length <= _maxCachedKeyLength) {
      var hash = length;
      var bits = 0;
      for (var i = start; i < end; i++) {
        final c = b[i];
        bits |= c;
        hash = (hash * 31 + c) & 0x3fffffff;
      }

      if (bits < 0x80) {
        final slot = (hash ^ (hash >> 9)) & (_keyCacheSize - 1);
        final cached = _keyCache[slot];
        if (cached != null && cached.length == length) {
          var i = 0;
          while (i < length && cached.codeUnitAt(i) == b[start + i]) {
            i++;
          }
          if (i == length) return cached;
        }

        return _keyCache[slot] = String.fromCharCodes(b, start, end);
      }
    }

    return utf8.decoder.convert(b, start, end);
  }

  List<dynamic> _decodeElements(int length) {
    // reject impossible lengths before allocating
    if (length > _buffer.length - _offset) {
      throw RangeError.range(length, 0, _buffer.length - _offset, 'length');
    }

    final list = List<dynamic>.filled(length, null, growable: true);
    for (var i = 0; i < length; i++) {
      list[i] = decode();
    }

    return list;
  }

  Object? _decodeAtom(int length, bool isUtf8) {
    final start = _skip(length);
    final b = _buffer;

    // recognise atoms that map to values without allocating a string.
    switch (length) {
      case 3: // nil
        if (b[start] == 0x6e && b[start + 1] == 0x69 && b[start + 2] == 0x6c) {
          return null;
        }
      case 4: // true, null
        if (b[start] == 0x74 &&
            b[start + 1] == 0x72 &&
            b[start + 2] == 0x75 &&
            b[start + 3] == 0x65) {
          return true;
        }
        if (b[start] == 0x6e &&
            b[start + 1] == 0x75 &&
            b[start + 2] == 0x6c &&
            b[start + 3] == 0x6c) {
          return null;
        }
      case 5: // false
        if (b[start] == 0x66 &&
            b[start + 1] == 0x61 &&
            b[start + 2] == 0x6c &&
            b[start + 3] == 0x73 &&
            b[start + 4] == 0x65) {
          return false;
        }
    }

    return isUtf8
        ? utf8.decoder.convert(b, start, _offset)
        : String.fromCharCodes(b, start, _offset);
  }

  Object _decodeBig(int length, bool preferInt) {
    final negative = _buffer[_offset++] != 0;
    final start = _skip(length);

    if (preferInt && !jsNumbers && length <= 8) {
      var value = 0;
      for (var i = _offset - 1; i >= start; i--) {
        value = (value << 8) | _buffer[i];
      }
      if (value >= 0) return negative ? -value : value;
      if (negative && value == -value) return value;
    }

    final magnitude = _readMagnitude(start, length);
    return negative ? -magnitude : magnitude;
  }

  /// Reads the non-negative big integer stored LSB first in the [length] bytes from [start].
  ///
  /// Merging halves takes O(n log n) time, where adding a byte at a time takes O(n^2). Also `BigInt.parse` is slower.
  BigInt _readMagnitude(int start, int length) {
    if (length <= bigIntLeafBytes) {
      var value = 0;
      for (var i = start + length - 1; i >= start; i--) {
        value = (value << 8) | _buffer[i];
      }
      return BigInt.from(value);
    }

    final low = length >> 1;
    return (_readMagnitude(start + low, length - low) << (low * 8)) |
        _readMagnitude(start, low);
  }
}
