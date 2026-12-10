// ignore_for_file: prefer_void_to_null

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:eterl/eterl.dart';
import 'package:test/test.dart';

// TODO: Maybe create a separate file for encoding/decoding.

const helloWorldList = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
const helloWorldListWithNull = [1, 2, 3, 4, 5, 0, 6, 7, 8, 9, 10, 11];

void main() {
  group('Decoder', () {
    test('Short list via string with null byte', () {
      final unpacked =
          eterl.unpack<List<int>>([131, 107, 0, 12, ...helloWorldListWithNull]);
      expect(unpacked, equals(helloWorldListWithNull));
    });

    test('Short list via string without null byte', () {
      final unpacked =
          eterl.unpack<List<int>>([131, 107, 0, 11, ...helloWorldList]);

      expect(unpacked, equals(helloWorldList));
    });

    test('Binary with null byte', () {
      expect(
        eterl.unpack<String>([
          131,
          109,
          0,
          0,
          0,
          12,
          104,
          101,
          108,
          108,
          111,
          0,
          32,
          119,
          111,
          114,
          108,
          100
        ]),
        'hello\u0000 world',
      );
    });

    test('Binary without null byte', () {
      final unpacked = eterl.unpack<String>([
        131,
        109,
        0,
        0,
        0,
        11,
        104,
        101,
        108,
        108,
        111,
        32,
        119,
        111,
        114,
        108,
        100
      ]);

      expect(unpacked, 'hello world');
    });

    test('Map', () {
      final data = [
        131,
        116,
        0,
        0,
        0,
        3,
        109,
        0,
        0,
        0,
        1,
        97,
        97,
        1,
        109,
        0,
        0,
        0,
        1,
        50,
        97,
        2,
        109,
        0,
        0,
        0,
        1,
        51,
        108,
        0,
        0,
        0,
        3,
        97,
        1,
        97,
        2,
        97,
        3,
        106
      ];

      expect(
        eterl.unpack<Map>(data),
        equals(
          {
            'a': 1,
            '2': 2,
            '3': [1, 2, 3]
          },
        ),
      );
    });

    test('False', () {
      expect(
        eterl.unpack<bool>([131, 115, 5, 102, 97, 108, 115, 101]),
        false,
      );
    });

    test('True', () {
      expect(eterl.unpack<bool>([131, 115, 4, 116, 114, 117, 101]), true);
    });

    test('Nil token is an empty list', () {
      expect(eterl.unpack<List>([131, 106]), []);
    });

    test('Nil atom is null', () {
      expect(eterl.unpack<Null>([131, 115, 3, 110, 105, 108]), null);
    });

    test('Null is null', () {
      expect(eterl.unpack<Null>([131, 115, 4, 110, 117, 108, 108]), null);
    });

    group('Doubles', () {
      test('First double', () {
        final data = [
          131,
          99,
          50,
          46,
          53,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          48,
          101,
          43,
          48,
          48,
          0,
          0,
          0,
          0,
          0,
        ];

        expect(eterl.unpack<double>(data), equals(2.5));
      });

      test('Second double', () {
        final data = [
          131,
          99,
          53,
          46,
          49,
          53,
          49,
          50,
          49,
          50,
          51,
          56,
          52,
          49,
          50,
          51,
          52,
          51,
          49,
          50,
          53,
          48,
          48,
          48,
          101,
          43,
          49,
          51,
          0,
          0,
          0,
          0,
          0,
        ];

        expect(eterl.unpack<double>(data), equals(51512123841234.31));
      });

      test('New double 1', () {
        expect(eterl.unpack<double>([131, 70, 64, 4, 0, 0, 0, 0, 0, 0]),
            equals(2.5));
      });

      test('New double 2', () {
        final unpacked = [131, 70, 66, 199, 108, 204, 235, 237, 105, 40];
        expect(eterl.unpack<double>(unpacked), equals(51512123841234.31));
      });
    });
    test('Small int', () {
      int total = 0;
      for (int i = 0; i < 256; i++) {
        final unpacked = eterl.unpack<int>([131, 97, i]);
        total += unpacked;
      }

      expect(total, equals(32640));
    });

    group('Int32', () {
      test('Int32 - 1', () {
        expect(eterl.unpack<int>([131, 98, 0, 0, 4, 0]), equals(1024));
      });
      test('Int32 - 2', () {
        expect(eterl.unpack<int>([131, 98, 128, 0, 0, 0]), equals(-2147483648));
      });
      test('Int32 - 3', () {
        expect(eterl.unpack<int>([131, 98, 127, 255, 255, 255]),
            equals(2147483647));
      });
    });

    group('Small BigInts', () {
      test('Small BigInts - 1', () {
        expect(eterl.unpack([131, 110, 4, 1, 1, 2, 3, 4]), equals(-67305985));
      });
      test('Small BigInts - 2', () {
        expect(eterl.unpack([131, 110, 4, 0, 1, 2, 3, 4]), equals(67305985));
      });
      test('Small BigInts - 3', () {
        expect(eterl.unpack([131, 110, 10, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]),
            equals(BigInt.parse('47390263963055590408705')));
      });
    });

    group('Large BigInts', () {
      late final List<int> data;
      test('Large BigInt - 1', () {
        data = [
          131,
          111,
          0,
          0,
          1,
          0,
          0,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          28,
          199,
          113,
          22,
          163,
          161,
          231,
          18,
          130,
          10,
          140,
          88,
          232,
          79,
          41,
          99,
          87,
          160,
          31,
          239,
          212,
          9,
          5,
          208,
          206,
          87,
          81,
          246,
          53,
          178,
          215,
          172,
          140,
          169,
          180,
          33,
          82,
          13,
          69,
          8,
          242,
          141,
          255,
          96,
          221,
          202,
          68,
          140,
          189,
          213,
          98,
          4,
          49,
          253,
          0,
          197,
          202,
          104,
          209,
          131,
          150,
          170,
          19,
          94,
          212,
          245,
          195,
          220,
          229,
          139,
          107,
          230,
          29,
          60,
          56,
          237,
          150,
          126,
          12,
          44,
          208,
          207,
          249,
          80,
          146,
          221,
          125,
          152,
          15,
          39,
          124,
          20,
          199,
          180,
          178,
          209,
          155,
          138,
          97,
          145,
          61,
          252,
          128,
          215,
          20,
          37,
          196,
          3,
          126,
          19,
          0,
          255,
          1,
          88,
          136,
          207,
          38,
          78,
          46,
          46,
          145,
          149,
          228,
          150,
          44,
          20,
          72,
          9,
          57,
          165,
          193,
          69,
          132,
          207,
          89,
          254,
          121,
          28,
          3,
          31,
          151,
          8,
          119,
          77,
          187,
          226,
          242,
          129,
          144,
          212,
          140,
          1,
          94,
          91,
          227,
          101,
          4,
          64,
          45,
          96,
          102,
          81,
          218,
          17,
          160,
          136,
          47,
          63,
          204,
          120,
          202,
          146,
          67,
          172,
          167,
          189,
          251,
          227,
          28,
          87,
          4,
          88,
        ];
        expect(eterl.unpack(data), equals(BigInt.parse('1' * 617)));
      });

      test('Large BigInt - 2', () {
        final uin8ListData = Uint8List.fromList(data);
        uin8ListData.buffer.asByteData().setUint8(6, 1);
        expect(
            eterl.unpack(uin8ListData), equals(BigInt.parse('-${'1' * 617}')));
      });
    });

    test('Atoms', () {
      expect(
          eterl.unpack([
            131,
            100,
            0,
            13,
            103,
            117,
            105,
            108,
            100,
            32,
            109,
            101,
            109,
            98,
            101,
            114,
            115
          ]),
          equals('guild members'));
    });

    group('Tuples', () {
      test('Tuple - 1', () {
        final unpacked = [
          131,
          104,
          3,
          109,
          0,
          0,
          0,
          6,
          118,
          97,
          110,
          105,
          115,
          104,
          97,
          1,
          97,
          4
        ];
        expect(eterl.unpack(unpacked), equals(['vanish', 1, 4]));
      });

      test('Tuple - 2', () {
        final unpacked = [
          131,
          105,
          0,
          0,
          0,
          3,
          109,
          0,
          0,
          0,
          6,
          118,
          97,
          110,
          105,
          115,
          104,
          97,
          1,
          97,
          4
        ];
        expect(eterl.unpack(unpacked), equals(['vanish', 1, 4]));
      });
    });

    group('Malformed tokens', () {
      test('Malformed token - 1', () {
        final data = [
          131,
          113,
          0,
          0,
          0,
          3,
          97,
          2,
          97,
          2,
          97,
          3,
          108,
          0,
          0,
          0,
          3,
          97,
          1,
          97,
          2,
          97,
          3,
          106,
          109,
          0,
          0,
          0,
          1,
          97,
          97,
          1,
        ];
        expect(() => eterl.unpack(data), throwsException);
      });

      test('Malformed token - 2', () {
        expect(() => eterl.unpack([131, 107, 0]), throwsRangeError);
      });
    });

    test('Malformed list', () {
      expect(() => eterl.unpack([131, 116, 0, 0, 0, 3, 97, 2, 97, 2, 97, 3]),
          throwsRangeError);
    });

    test('Wrong version', () {
      expect(() => eterl.unpack([130]), throwsException);
    });

    group('as StreamTransformer', () {
      test('correctly closes', () {
        final stream = Stream<List<int>>.empty();

        expect(stream.transform(eterl.unpacker()), emitsDone);
      });

      test('correctly decodes', () {
        final stream = Stream.fromIterable([
          [131, 97, 1],
          [131, 97, 2],
          [131, 97, 3],
        ]);

        expect(stream.transform(eterl.unpacker()), emitsInOrder([1, 2, 3]));
      });
    });
  });

  group('Encoder', () {
    test('String with null byte', () {
      final expected = [
        131,
        109,
        0,
        0,
        0,
        12,
        104,
        101,
        108,
        108,
        111,
        0,
        32,
        119,
        111,
        114,
        108,
        100
      ];

      expect(expected, equals(eterl.pack('hello\u0000 world')));
    });

    test('String without null byte', () {
      final expected = [
        131,
        109,
        0,
        0,
        0,
        11,
        104,
        101,
        108,
        108,
        111,
        32,
        119,
        111,
        114,
        108,
        100
      ];

      expect(expected, equals(eterl.pack('hello world')));
    });

    test('Map', () {
      final expected = [
        131,
        116,
        0,
        0,
        0,
        3,
        109,
        0,
        0,
        0,
        1,
        97,
        97,
        1,
        109,
        0,
        0,
        0,
        1,
        50,
        97,
        2,
        109,
        0,
        0,
        0,
        1,
        51,
        108,
        0,
        0,
        0,
        3,
        97,
        1,
        97,
        2,
        97,
        3,
        106
      ];

      expect(
        expected,
        equals(
          eterl.pack(
            {
              'a': 1,
              2: 2,
              3: [1, 2, 3]
            },
          ),
        ),
      );
    });

    test('False', () {
      final expected = [131, 119, 5, 102, 97, 108, 115, 101];
      expect(expected, equals(eterl.pack(false)));
    });

    test('True', () {
      final expected = [131, 119, 4, 116, 114, 117, 101];
      expect(expected, equals(eterl.pack(true)));
    });

    test('Null is nil atom', () {
      final expected = [131, 119, 3, 110, 105, 108];
      expect(expected, equals(eterl.pack(null)));
    });

    group('Doubles as new doubles', () {
      test('New Double - 1', () {
        final expected = [131, 70, 64, 4, 0, 0, 0, 0, 0, 0];
        expect(expected, equals(eterl.pack(2.5)));
      });

      test('Double - 2', () {
        final expected = [131, 70, 66, 199, 108, 204, 235, 237, 105, 40];
        expect(expected, equals(eterl.pack(51512123841234.31)));
      });
    });

    test('Small ints', () {
      final result = <List<int>>[];

      for (int i = 0; i < 256; i++) {
        final data = eterl.pack(i);
        result.add(data);
      }

      expect(result, equals(List.generate(256, (index) => [131, 97, index])));
    });

    group('Int32', () {
      test('Int32 - 1', () {
        final expected = [131, 98, 0, 0, 4, 0];
        expect(expected, equals(eterl.pack(1024)));
      });

      test('Int32 - 2', () {
        final expected = [131, 98, 128, 0, 0, 0];
        expect(expected, equals(eterl.pack(-(1 << 31))));
      });

      test('Int32 - 3', () {
        final expected = [131, 98, 127, 255, 255, 255];
        expect(expected, equals(eterl.pack((1 << 31) - 1)));
      });
    });

    group('BigInts', () {
      test('BigInt - 1', () {
        final expected = [131, 110, 4, 0, 0, 0, 0, 128];
        expect(expected, equals(eterl.pack(pow(2, 31))));
      });
      test('BigInt - 2', () {
        final expected = [131, 110, 4, 1, 1, 0, 0, 128];
        expect(expected, equals(eterl.pack(-1 - pow(2, 31))));
      });
      test('BigInt - 3', () {
        final expected = [131, 110, 4, 1, 1, 2, 3, 4];
        expect(expected, equals(eterl.pack(BigInt.from(-67305985))));
      });
      test('BigInt - 4', () {
        final expected = [131, 110, 4, 0, 1, 2, 3, 4];
        expect(expected, equals(eterl.pack(BigInt.from(67305985))));
      });
      test('BigInt - 5', () {
        final expected = [131, 110, 8, 1, 1, 2, 3, 4, 5, 6, 7, 8];
        expect(expected, equals(eterl.pack(BigInt.from(-578437695752307201))));
      });
      test('BigInt - 6', () {
        final expected = [131, 110, 8, 0, 1, 2, 3, 4, 5, 6, 7, 8];
        expect(expected, equals(eterl.pack(BigInt.from(578437695752307201))));
      });
    });

    test('List', () {
      final expected = [
        131,
        108,
        0,
        0,
        0,
        4,
        97,
        1,
        109,
        0,
        0,
        0,
        3,
        116,
        119,
        111,
        70,
        64,
        8,
        204,
        204,
        204,
        204,
        204,
        205,
        109,
        0,
        0,
        0,
        4,
        102,
        111,
        117,
        114,
        106,
      ];

      expect(expected, equals(eterl.pack([1, 'two', 3.1, 'four'])));
    });

    test('Empty list', () {
      expect([131, 106], equals(eterl.pack([])));
    });

    group('as StreamTransformer', () {
      test('correctly closes', () {
        final stream = Stream<Object>.empty();

        expect(stream.transform(eterl.packer().cast()), emitsDone);
      });

      test('correctly encodes', () {
        final stream = Stream.fromIterable([1, 2, 3]);

        expect(
          stream.transform(eterl.packer().cast()),
          emitsInOrder(
            [
              [131, 97, 1],
              [131, 97, 2],
              [131, 97, 3],
            ],
          ),
        );
      });
    });

    test('Unsupported types throw instead of producing corrupt output', () {
      expect(() => eterl.pack({1, 2}), throwsArgumentError);
      expect(() => eterl.pack({'a': Object()}), throwsArgumentError);
      expect(eterl.pack(1), equals([131, 97, 1]));
    });

    test('Strings are encoded like utf8.encode', () {
      const strings = [
        '',
        'ascii only',
        'é ü ß ÿ',
        '€ ☃ 中文',
        '😀 🤩 💀',
        'mixed é€😀 ascii',
        '\ud800',
        'a\udc00b',
        '\ud83d😀',
        '\u0000\u007f\u0080߿ࠀ￿',
      ];

      for (final string in strings) {
        final encoded = utf8.encode(string);
        expect(
          eterl.pack(string),
          equals([
            131,
            109,
            ...(ByteData(4)..setUint32(0, encoded.length)).buffer.asUint8List(),
            ...encoded
          ]),
          reason: string,
        );
      }
    });

    test('Map keys are converted to strings', () {
      expect(
        eterl.unpack(eterl.pack({1: 'a', null: 'b', true: 'c'})),
        equals({'1': 'a', 'null': 'b', 'true': 'c'}),
      );
    });

    test('Reentrant encoding from toString', () {
      final key = _PackingKey();
      expect(eterl.unpack(eterl.pack({key: 1})), equals({'[131, 97, 7]': 1}));
    });

    test('Buffer growth and large payloads', () {
      final large = {
        for (var i = 0; i < 20000; i++) 'key $i': ['value é $i', i * 1000003],
      };
      expect(eterl.unpack(eterl.pack(large)), equals(large));
      expect(eterl.pack('hi'), equals([131, 109, 0, 0, 0, 2, 104, 105]));
      expect(eterl.pack(large, 1 << 20), equals(eterl.pack(large)));
    });
  });

  group('Round trips', () {
    test('Integers across every encoding boundary', () {
      const values = [
        0,
        255,
        256,
        -1,
        2147483647,
        -2147483648,
        2147483648,
        -2147483649,
        1 << 40,
        -(1 << 40),
        1234567890123456789,
        9223372036854775807,
        -9223372036854775807 - 1,
      ];

      for (final value in values) {
        expect(eterl.unpack(eterl.pack(value)), equals(value),
            reason: '$value');
      }
    });

    test('64-bit SMALL_BIG_EXT encoding', () {
      expect(
        eterl.pack(1234567890123456789),
        equals([131, 110, 8, 0, 21, 129, 233, 125, 244, 16, 34, 17]),
      );
      expect(
        eterl.pack(-9223372036854775807 - 1),
        equals([131, 110, 8, 1, 0, 0, 0, 0, 0, 0, 0, 128]),
      );
    });

    test('BigInts', () {
      final values = [
        BigInt.zero,
        BigInt.one,
        BigInt.parse('9223372036854775808'), // max int64 + 1
        BigInt.parse('18446744073709551615'), // max uint64
        -BigInt.parse('9223372036854775809'), // min int64 - 1
        BigInt.parse('1' * 100),
        -(BigInt.one << 70),
        BigInt.parse('-${'9' * 1000}'), // LARGE_BIG_EXT
      ];

      for (final value in values) {
        final decoded = eterl.unpack<Object>(eterl.pack(value));
        expect(decoded is int ? BigInt.from(decoded) : decoded, equals(value),
            reason: '$value');
      }
    });

    test('BigInt byte layout for every length', () {
      final random = Random(131);
      for (var length = 0; length < 300; length++) {
        var value = BigInt.zero;
        for (var i = 0; i < length; i++) {
          value = (value << 8) | BigInt.from(random.nextInt(255) + 1);
        }

        for (final v in [value, -value]) {
          final encoded = eterl.pack(v);
          expect(encoded, equals(_referenceBigInt(v)), reason: '$v');

          final decoded = eterl.unpack<Object>(encoded);
          expect(decoded is int ? BigInt.from(decoded) : decoded, equals(v),
              reason: '$v');
        }
      }
    });

    test('BigInts that fit decode as int, others as BigInt', () {
      expect(eterl.unpack(eterl.pack(BigInt.from(-67305985))), isA<int>());
      expect(eterl.unpack(eterl.pack(BigInt.parse('9223372036854775808'))),
          isA<BigInt>());
      expect(eterl.unpack(eterl.pack(-BigInt.parse('9223372036854775808'))),
          equals(-9223372036854775807 - 1));
    });

    test('Nested values', () {
      final value = {
        'a': [
          1,
          -2.5,
          'three',
          null,
          true,
          false,
          [],
          <String, dynamic>{},
          {'urethra': 'é😀'},
        ],
        'b': 12345678901234,
      };
      expect(eterl.unpack(eterl.pack(value)), equals(value));
    });
  });

  group('Decoder edge cases', () {
    test('Latin-1 atoms', () {
      expect(eterl.unpack([131, 115, 2, 0xe9, 0xe8]), equals('éè'));
      expect(eterl.unpack([131, 100, 0, 1, 0xff]), equals('ÿ'));
    });

    test('UTF-8 atoms', () {
      expect(eterl.unpack([131, 119, 2, 0xc3, 0xa9]), equals('é'));
      expect(eterl.unpack([131, 118, 0, 2, 0xc3, 0xa9]), equals('é'));
    });

    test('Atoms close to the special ones are strings', () {
      expect(eterl.unpack([131, 119, 3, 110, 105, 109]), equals('nim'));
      expect(eterl.unpack([131, 119, 4, 116, 114, 117, 102]), equals('truf'));
      expect(
          eterl.unpack([131, 119, 5, 102, 97, 108, 115, 102]), equals('falsf'));
    });

    test('Improper lists throw', () {
      expect(() => eterl.unpack([131, 108, 0, 0, 0, 1, 97, 1, 97, 2]),
          throwsFormatException);
    });

    test('Impossible lengths are rejected before allocating', () {
      expect(() => eterl.unpack([131, 108, 255, 255, 255, 255, 106]),
          throwsRangeError);
      expect(
          () => eterl.unpack([131, 109, 255, 255, 255, 255]), throwsRangeError);
      expect(() => eterl.unpack([131, 110, 8, 0, 1]), throwsRangeError);
    });

    test('Uint8List views with an offset', () {
      final backing = Uint8List.fromList([0, 0, 131, 98, 0, 0, 4, 0, 9]);
      expect(eterl.unpack(Uint8List.sublistView(backing, 2, 8)), equals(1024));
    });

    test('Decoding does not alias the input', () {
      final bytes = eterl.pack('hello');
      final decoded = eterl.unpack<String>(bytes);
      bytes.fillRange(0, bytes.length, 0);
      expect(decoded, equals('hello'));
    });

    test('Map keys of every kind', () {
      expect(
        eterl.unpack([
          131, 116, 0, 0, 0, 7, //
          109, 0, 0, 0, 3, 110, 105, 108, 97, 1, // "nil" => 1
          119, 3, 110, 105, 108, 97, 2, // nil => 2
          119, 2, 105, 100, 97, 3, // id => 3
          115, 1, 0xe9, 97, 4, // Latin-1 'é' => 4
          109, 0, 0, 0, 3, 0xe2, 0x82, 0xac, 97, 5, // UTF-8 "€" => 5
          97, 6, 97, 6, // 6 => 6
          119, 4, 116, 114, 117, 101, 97, 7, // true => 7
        ]),
        equals({
          'nil': 1,
          'null': 2,
          'id': 3,
          'é': 4,
          '€': 5,
          // six sebenn
          '6': 6,
          'true': 7,
        }),
      );

      final long = {'k' * 33: 1, 'k' * 32: 2, 'ké' * 10: 3};
      expect(eterl.unpack(eterl.pack(long)), equals(long));
      expect(eterl.unpack(eterl.pack(long)), equals(long));
    });

    test('Chunked conversion with addSlice', () {
      final results = <Object?>[];
      var closed = false;
      final sink = eterl.decoder.startChunkedConversion(
        ChunkedConversionSink.withCallback((chunks) {
          results.addAll(chunks);
          closed = true;
        }),
      ) as ByteConversionSink;

      sink.addSlice([0, 131, 97, 4, 0], 1, 4, false);
      sink.addSlice(Uint8List.fromList([131, 97, 5]), 0, 3, true);

      expect(results, equals([4, 5]));
      expect(closed, isTrue);
    });
  });
}

List<int> _referenceBigInt(BigInt value) {
  final digits = <int>[];
  for (var m = value.abs(); m > BigInt.zero; m >>= 8) {
    digits.add((m & BigInt.from(0xff)).toInt());
  }

  final length = digits.length;
  return [
    131,
    if (length < 256) ...[
      110,
      length
    ] else ...[
      111,
      ...(ByteData(4)..setUint32(0, length)).buffer.asUint8List()
    ],
    value.isNegative ? 1 : 0,
    ...digits,
  ];
}

class _PackingKey {
  @override
  String toString() => eterl.pack(7).toString();
}
