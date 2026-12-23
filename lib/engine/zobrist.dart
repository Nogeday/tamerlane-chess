import 'dart:typed_data';

import 'pieces.dart';
import 'squares.dart';

/// Deterministic 64-bit Zobrist hash tables represented as split 32-bit
/// `(lo, hi)` pairs so hashing is bit-exact identical on Dart VM, Android AOT,
/// and JavaScript (Dart Web).
final class Zobrist {
  Zobrist._() {
    var s0 = 0x9E3779B9;
    var s1 = 0x85EBCA6B;

    int next32() {
      // Xorshift32* style deterministic mixing strictly within 32-bit unsigned.
      var x = s0;
      x ^= (x << 13) & 0xFFFFFFFF;
      x ^= (x >>> 17);
      x ^= (x << 5) & 0xFFFFFFFF;
      s0 = x & 0xFFFFFFFF;

      var y = (s1 + 0x7F4A7C15) & 0xFFFFFFFF;
      y = (((y ^ (y >>> 16)) * 0x21F0AAAD) & 0xFFFFFFFF);
      y = (((y ^ (y >>> 15)) * 0x735A2D97) & 0xFFFFFFFF);
      y = (y ^ (y >>> 15)) & 0xFFFFFFFF;
      s1 = y;

      return (s0 ^ s1) & 0xFFFFFFFF;
    }

    const pieceTableSize = Piece.maxCode * Squares.totalSquares;
    pieceLo = Uint32List(pieceTableSize);
    pieceHi = Uint32List(pieceTableSize);
    for (int i = 0; i < pieceTableSize; i++) {
      pieceLo[i] = next32();
      pieceHi[i] = next32();
    }

    sideBlackLo = next32();
    sideBlackHi = next32();

    rightsLo = Uint32List(16);
    rightsHi = Uint32List(16);
    for (int i = 0; i < 16; i++) {
      rightsLo[i] = next32();
      rightsHi[i] = next32();
    }

    arrivalsWhiteLo = Uint32List(4);
    arrivalsWhiteHi = Uint32List(4);
    arrivalsBlackLo = Uint32List(4);
    arrivalsBlackHi = Uint32List(4);
    for (int i = 0; i < 4; i++) {
      arrivalsWhiteLo[i] = next32();
      arrivalsWhiteHi[i] = next32();
      arrivalsBlackLo[i] = next32();
      arrivalsBlackHi[i] = next32();
    }
  }

  static final Zobrist instance = Zobrist._();

  late final Uint32List pieceLo;
  late final Uint32List pieceHi;

  late final int sideBlackLo;
  late final int sideBlackHi;

  late final Uint32List rightsLo;
  late final Uint32List rightsHi;

  late final Uint32List arrivalsWhiteLo;
  late final Uint32List arrivalsWhiteHi;
  late final Uint32List arrivalsBlackLo;
  late final Uint32List arrivalsBlackHi;

  static int pieceIndex(int piece, int sq) => piece * Squares.totalSquares + sq;

  /// Formats a split `(lo, hi)` key into a canonical 16-char lowercase hex key.
  static String toHex(int lo, int hi) =>
      '${hi.toRadixString(16).padLeft(8, '0')}${lo.toRadixString(16).padLeft(8, '0')}';
}
