import 'squares.dart';

/// Move categories for Tamerlane Chess.
abstract final class MoveType {
  static const int normal = 0;
  static const int placement = 1;
  static const int kingExchange = 2;
  static const int citadelDraw = 3;
  static const int citadelSwap = 4;
  static const int secondArrivalTeleport = 5;
}

/// Zero-allocation 29-bit packed move integer.
///
/// Layout:
/// - bits  0..6  : `from` square (0..111)
/// - bits  7..13 : `to` square (0..111)
/// - bits 14..16 : [MoveType] (0..5)
/// - bits 17..23 : `aux` square (partnerSq for citadelSwap, homeSq for 2nd arrival)
/// - bits 24..28 : `promoKind` (0 if none, else [PieceKind])
abstract final class Move {
  static const int none = 0;

  static int make(
    int from,
    int to, {
    int type = MoveType.normal,
    int aux = 0,
    int promoKind = 0,
  }) {
    return (from & 0x7F) |
        ((to & 0x7F) << 7) |
        ((type & 0x07) << 14) |
        ((aux & 0x7F) << 17) |
        ((promoKind & 0x1F) << 24);
  }

  static int from(int m) => m & 0x7F;

  static int to(int m) => (m >> 7) & 0x7F;

  static int type(int m) => (m >> 14) & 0x07;

  static int aux(int m) => (m >> 17) & 0x7F;

  static int promoKind(int m) => (m >> 24) & 0x1F;

  /// Canonical unambiguous coordinate representation for serialization & tests:
  /// - normal / 2nd arrival / citadelDraw: `from-to` (e.g. `f9-f10`, `a8-bc`)
  /// - citadelSwap: `from-to:partner` (e.g. `a8-bc:f5`)
  /// - placement: `from@to` (e.g. `k10@e5`)
  /// - kingExchange: `from<>to` (e.g. `f1<>b4`)
  static String toCoordinateString(int m) {
    final f = Squares.name(from(m));
    final t = Squares.name(to(m));
    switch (type(m)) {
      case MoveType.placement:
        return '$f@$t';
      case MoveType.kingExchange:
        return '$f<>$t';
      case MoveType.citadelSwap:
        return '$f-$t:${Squares.name(aux(m))}';
      default:
        return '$f-$t';
    }
  }
}
