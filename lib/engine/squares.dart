/// Board square indices (0..111) and coordinate utilities for Tamerlane Chess.
///
/// Main board: 11 files (`a`..`k`, 0..10) x 10 ranks (`1`..`10`, 0..9).
/// `sq = rank * 11 + file` for main board squares `0..109`.
/// Citadels: `citadelWhite` (`wc`) = 110, `citadelBlack` (`bc`) = 111.
abstract final class Squares {
  static const int files = 11;
  static const int ranks = 10;
  static const int mainBoardCount = 110;
  static const int citadelWhite = 110;
  static const int citadelBlack = 111;
  static const int totalSquares = 112;
  static const int none = -1;

  // Important fixed squares.
  static const int f3 = 2 * 11 + 5; // 27: White King's Pawn start square
  static const int f8 = 7 * 11 + 5; // 82: Black King's Pawn start square
  static const int k1 = 0 * 11 + 10; // 10
  static const int k2 = 1 * 11 + 10; // 21
  static const int k3 = 2 * 11 + 10; // 32
  static const int a8 = 7 * 11 + 0; // 77
  static const int a9 = 8 * 11 + 0; // 88
  static const int a10 = 9 * 11 + 0; // 99

  static const String _fileChars = 'abcdefghijk';

  static int fromFileRank(int file, int rank) => rank * files + file;

  static int file(int sq) => sq % files;

  static int rank(int sq) => sq ~/ files;

  static bool isOnMainBoard(int sq) => sq >= 0 && sq < mainBoardCount;

  static bool isCitadel(int sq) => sq == citadelWhite || sq == citadelBlack;

  static bool isValidCoords(int file, int rank) =>
      file >= 0 && file < files && rank >= 0 && rank < ranks;

  static int rotate180(int sq) {
    if (sq == citadelWhite) return citadelBlack;
    if (sq == citadelBlack) return citadelWhite;
    return (mainBoardCount - 1) - sq;
  }

  static String name(int sq) {
    if (sq == citadelWhite) return 'wc';
    if (sq == citadelBlack) return 'bc';
    if (!isOnMainBoard(sq)) return '--';
    return '${_fileChars[file(sq)]}${rank(sq) + 1}';
  }

  static int parse(String s) {
    if (s == 'wc') return citadelWhite;
    if (s == 'bc') return citadelBlack;
    if (s.length < 2 || s.length > 3) {
      throw FormatException('Invalid square name: $s');
    }
    final f = _fileChars.indexOf(s[0]);
    final r = int.tryParse(s.substring(1));
    if (f < 0 || r == null || r < 1 || r > ranks) {
      throw FormatException('Invalid square name: $s');
    }
    return fromFileRank(f, r - 1);
  }
}
