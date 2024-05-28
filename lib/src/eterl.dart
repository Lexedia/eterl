import 'dart:typed_data';
import 'dart:convert';

import 'package:eterl/src/decoder.dart';
import 'package:eterl/src/encoder.dart';

/// Eterl encoder and decoder.
final class Eterl implements Codec<Object?, List<int>> {
  const Eterl._();

  /// Unpack encoded data from the Erlang External Term Format into a Dart object.
  ///
  /// The decoded data is then returned as a Dart object.
  /// The type of the returned object is specified as [T].
  T unpack<T extends Object?>(List<int> toDecode) {
    final decoder = Decoder(Uint8List.fromList(toDecode));

    return decoder.decode() as T;
  }

  /// Pack a Dart object into the Erlang External Term Format.
  /// The encoded data is then returned as a [Uint8List].
  Uint8List pack<T extends Object?>(T toEncode,
      [int defaultBufferSize = Encoder.defaultBufferSize]) {
    final encoder = Encoder(defaultBufferSize);

    return encoder.encode(toEncode);
  }

  /// Returns an [EterlDecoder] that can be used to decode data from Erlang.
  EterlDecoder<T> unpacker<T extends Object?>() => _EterlDecoderImpl<T>();

  /// Returns an [EterlEncoder] that can be used to encode data to Erlang.
  EterlEncoder packer() => _EterlEncoderImpl();

  @override
  Converter<Object?, List<int>> get encoder => _EterlEncoderImpl();

  @override
  Converter<List<int>, Object?> get decoder => _EterlDecoderImpl<Object?>();

  @override
  Object? decode(List<int> toDecode) => unpack(toDecode);

  @override
  List<int> encode(Object? toEncode) => pack(toEncode);

  @override
  Codec<List<int>, R> fuse<R>(Codec<Object?, R> other) {
    throw UnimplementedError();
  }

  @override
  Codec<List<int>, Object?> get inverted {
    throw UnimplementedError();
  }
}

abstract class EterlEncoder extends Converter<Object?, List<int>> {}

abstract class EterlDecoder<T> extends Converter<List<int>, T> {}

class _EterlDecoderImpl<T> extends Converter<List<int>, T>
    implements EterlDecoder<T> {
  @override
  T convert(List<int> input) => eterl.unpack(input);

  @override
  ByteConversionSink startChunkedConversion(Sink<T> sink) {
    return _EterlDecoderConversionSink<T>(sink);
  }
}

class _EterlEncoderImpl extends Converter<dynamic, List<int>>
    implements EterlEncoder {
  @override
  List<int> convert(dynamic input) => eterl.pack(input);

  @override
  Sink<dynamic> startChunkedConversion(Sink<List<int>> sink) {
    return _EterlEncoderConversionSink(sink);
  }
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

class _EterlEncoderConversionSink implements ChunkedConversionSink<List<int>> {
  final Sink<List<int>> _sink;
  _EterlEncoderConversionSink(this._sink);

  @override
  void add(List<int> chunk) {
    _sink.add(eterl.pack(chunk));
  }

  @override
  void close() {
    _sink.close();
  }
}

class _EterlDecoderConversionSink<T> extends ByteConversionSink {
  final Sink<T> _sink;
  _EterlDecoderConversionSink(this._sink);

  @override
  void add(List<int> chunk) {
    _sink.add(eterl.unpack<T>(chunk));
  }

  @override
  void close() {
    _sink.close();
  }

  @override
  void addSlice(List<int> chunk, int startIndex, int endIndex, bool isLast) {
    if (isLast) close();
    add(chunk.sublist(startIndex, endIndex));
  }
}
