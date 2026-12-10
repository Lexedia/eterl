const int version = 131;

const int newFloatExt = 70;

const int smallIntegerExt = 97;
const int integerExt = 98;
const int floatExt = 99;
const int atomExt = 100;

const int smallTupleExt = 104;
const int largeTupleExt = 105;
const int nilExt = 106;
const int stringExt = 107;
const int listExt = 108;
const int binaryExt = 109;
const int smallBigExt = 110;
const int largeBigExt = 111;

const int smallAtomExt = 115;
const int mapExt = 116;

const int atomUtf8Ext = 118;
const int smallAtomUtf8Ext = 119;

const bool jsNumbers = identical(1, 1.0);

/// How many bytes of a big integer can be handled as an `int` at a time;
/// 7 bytes stay below 2^63, and 4 bytes within JavaScript's 32-bit bitwise ops.
const int bigIntLeafBytes = jsNumbers ? 4 : 7;
