import 'dart:convert';
import 'dart:typed_data';

import 'constants.dart';
import 'decoder.dart';
import 'encoder.dart';

/// Eterl encoder and decoder.
final class Eterl extends Codec<Object?, List<int>> {
  const Eterl._();

  /// Unpack encoded data from the Erlang External Term Format into a Dart object.
  ///
  /// The decoded data is then returned as a Dart object.
  /// The type of the returned object is specified as [T].
  ///
  /// A [Uint8List] is decoded in place, without being copied; prefer using it if you want to avoid unnecessary copies.
  T unpack<T extends Object?>(List<int> toDecode) {
    final buffer =
        toDecode is Uint8List ? toDecode : _copy(toDecode, 0, toDecode.length);

    return Decoder(buffer).decode() as T;
  }

  /// Pack a Dart object into the Erlang External Term Format.
  /// The encoded data is then returned as a [Uint8List].
  ///
  /// Throws an [ArgumentError] if [toEncode] is, or contains, a value that
  /// cannot be encoded.
  Uint8List pack<T extends Object?>(T toEncode,
          [int defaultBufferSize = Encoder.defaultBufferSize]) =>
      Encoder.pack(toEncode, defaultBufferSize);

  /// Returns a converter that can be used to decode data from Erlang.
  Converter<List<int>, T> unpacker<T extends Object?>() =>
      _EterlDecoderImpl<T>();

  /// Returns a converter that can be used to encode data to Erlang.
  Converter<Object?, List<int>> packer() => const _EterlEncoderImpl();

  @override
  Converter<Object?, List<int>> get encoder => const _EterlEncoderImpl();

  @override
  Converter<List<int>, Object?> get decoder =>
      const _EterlDecoderImpl<Object?>();

  @override
  Object? decode(List<int> encoded) => unpack(encoded);

  @override
  List<int> encode(Object? input) => pack(input);
}

final class _EterlDecoderImpl<T> extends Converter<List<int>, T> {
  const _EterlDecoderImpl();

  @override
  T convert(List<int> input) => eterl.unpack(input);

  @override
  ByteConversionSink startChunkedConversion(Sink<T> sink) =>
      _EterlDecoderConversionSink<T>(sink);
}

final class _EterlEncoderImpl extends Converter<Object?, List<int>> {
  const _EterlEncoderImpl();

  @override
  List<int> convert(Object? input) => eterl.pack(input);

  @override
  Sink<Object?> startChunkedConversion(Sink<List<int>> sink) =>
      _EterlEncoderConversionSink(sink);
}

/// Instance of the erlpack encoder and decoder.
const eterl = Eterl._();

/// Shorthand for [eterl.unpack].
///
/// This is useful when a shadowing `eterl` variable is present.
T eterlUnpack<T extends Object?>(List<int> toDecode) => eterl.unpack(toDecode);

/// Shorthand for [eterl.pack].
///
/// This is useful when a shadowing `eterl` variable is present.
Uint8List eterlPack<T extends Object?>(T toEncode,
        [int defaultBufferSize = Encoder.defaultBufferSize]) =>
    eterl.pack(toEncode, defaultBufferSize);

// A plain loop is several times faster than [Uint8List.fromList] or `setRange` for a generic `List<int>` on the VM.
// see https://dartbug.com/56052
// On dart2js tho, `fromList` is a native `new Uint8Array(list)`
Uint8List _copy(List<int> list, int start, int end) {
  if (jsNumbers) {
    return Uint8List.fromList(
        start == 0 && end == list.length ? list : list.sublist(start, end));
  }

  final bytes = Uint8List(end - start);
  for (var i = start; i < end; i++) {
    bytes[i - start] = list[i];
  }
  return bytes;
}

final class _EterlEncoderConversionSink
    implements ChunkedConversionSink<Object?> {
  final Sink<List<int>> _sink;

  _EterlEncoderConversionSink(this._sink);

  @override
  void add(Object? chunk) => _sink.add(eterl.pack(chunk));

  @override
  void close() => _sink.close();
}

final class _EterlDecoderConversionSink<T> extends ByteConversionSink {
  final Sink<T> _sink;

  _EterlDecoderConversionSink(this._sink);

  @override
  void add(List<int> chunk) => _sink.add(eterl.unpack<T>(chunk));

  @override
  void addSlice(List<int> chunk, int startIndex, int endIndex, bool isLast) {
    RangeError.checkValidRange(startIndex, endIndex, chunk.length);

    add(chunk is Uint8List
        ? Uint8List.sublistView(chunk, startIndex, endIndex)
        : _copy(chunk, startIndex, endIndex));

    if (isLast) close();
  }

  @override
  void close() => _sink.close();
}
