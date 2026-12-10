import 'package:benchmark_runner/benchmark_runner.dart';
import 'package:eterl/eterl.dart';

const data = {
  'a': 1,
  'b': {
    'c': [3, 4, 5],
    'd': {
      'c': [
        {'1': 2},
        3,
        'é	><,péé~~😀😉😐😑😍🤩😑😪😴😓😲'
      ]
    }
  },
  'd': null,
  'e': {
    'g': [
      {'h': null, 'i': 'j'},
      '147878194'
    ],
    'a__bb': '124',
    '124': 4,
    '9': ['\u0000']
  },
  '6': null,
};

final complexData = {
  ...data,
  'seven': BigInt.parse('1234567890123456789'),
  'eight': BigInt.parse('1234567890123456789012345678901234567890'),
  '9': BigInt.parse('-${'1' * 1000}'),
};

const gatewayPayload = {
  'op': 0,
  's': 42,
  't': 'MESSAGE_CREATE',
  'd': {
    'id': 1234567890123456789,
    'channel_id': 987654321098765432,
    'guild_id': 876543210987654321,
    'content': 'Im the jongler baby',
    'timestamp': '2026-12-10T12:34:56.789000+00:00',
    'edited_timestamp': null,
    'tts': false,
    'mention_everyone': false,
    'pinned': false,
    'type': 0,
    'flags': 0,
    'author': {
      'id': 112233445566778899,
      'username': 'lexedia',
      'global_name': 'Sleepy Stupid Girl',
      'avatar': 'a_0123456789abcdef0123456789abcdef',
      'public_flags': 4194560,
      'bot': false,
    },
    'member': {
      'roles': [111111111111111111, 222222222222222222, 333333333333333333],
      'joined_at': '2021-01-01T00:00:00.000000+00:00',
      'deaf': false,
      'mute': false,
      'nick': null,
    },
    'mentions': [],
    'attachments': [],
    'embeds': [
      {
        'type': 'rich',
        'title': 'Embed title',
        'description': 'Ünïcödé désçription 😀',
        'color': 16711680,
      }
    ],
  },
};

void main(List<String> args) {
  final inputs = {
    'hello world': 'hello world',
    'data': data,
    'Complex data': complexData,
    'Gateway payload': gatewayPayload,
  };
  final packed = {
    for (final MapEntry(:key, :value) in inputs.entries) key: eterl.pack(value),
  };

  group('Encoder', () {
    for (final MapEntry(:key, :value) in inputs.entries) {
      benchmark(key, () {
        eterl.pack(value);
      });
    }
  });

  group('Decoder', () {
    for (final MapEntry(:key, :value) in packed.entries) {
      benchmark(key, () {
        eterl.unpack(value);
      });
    }
  });
}
