## 1.2.1
- fix a minor performance issue on dart2js to use the native `Uint8Array`.

# 1.2.0
- `int`s outside the signed 32-bit range were silently truncated 
- negative big integers below the 64-bit range were unpacked clamped
  to the smallest `int`; they are now unpacked as `BigInt`s.
- packing a value of an unsupported type (e.g. a `Set`) produced
  corrupt output; it now throws an `ArgumentError`.
- `addSlice` with `isLast` on the decoder's chunked conversion sink
  closed the sink before adding the last value, losing it.
- `ATOM_EXT` and `SMALL_ATOM_EXT` are decoded as Latin-1, as per the
  specification, instead of UTF-8.
- improper lists now throw a `FormatException`, instead of being
  silently truncated and desynchronising the rest of the decoding.
- `Eterl.fuse` and `Eterl.inverted` no longer throw `UnimplementedError`.
- Malformed input now throws `FormatException`s instead of regular `Exeption`s
- On the web (dart2js), `int`s in the 32-bit range are packed as `INTEGER_EXT`
  rather than `SMALL_BIG_EXT`; dart2wasm now uses the VM's 64-bit `int` paths.
- as for the performances; packing is 1.5-4x faster and unpacking 1.2-3.5x faster on typical payloads, and big integers are converted up to 12x faster :3
  - `Uint8List` input is decoded in place instead of being copied.
  - Strings are UTF-8 encoded directly into a reused output buffer.
  - Repeated map keys are decoded from a small cache.
  - 64-bit `int`s no longer go through `BigInt`, and `BigInt`s are converted in O(n log n) instead of O(n^2).

# 1.1.0
- `Eterl` now implements `Codec` and `Converter`.
- Improved some performance issues.
- Added benchmarks.
- `Stream`s can now be transformed using `eterl.packer`.

# 1.0.4
- Close conversion sink when the underlying stream closes.

# 1.0.3
- Decode JS `BigInt`s as `BigInt`s instead of string.
- Fix some consistency issues.

# 1.0.2
- Fix list creation and removal of `decimal` package.

# 1.0.1
- Fix incorrect type casting.

# 1.0.0

- Fix deserialisation and serialisation of `BigInt`s.
- Add example.

## 0.0.2

- Fix bytes loosing reference.

## 0.0.1

- Initial version.
