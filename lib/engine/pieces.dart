import 'squares.dart';

/// Side colors.
abstract final class PieceColor {
  static const int white = 0;
  static const int black = 1;

  static int opponent(int color) => color ^ 1;

  static int forwardDelta(int color) => color == white ? 1 : -1;

  static int lastRank(int color) => color == white ? 9 : 0;

  static int ownCitadel(int color) =>
      color == white ? Squares.citadelWhite : Squares.citadelBlack;

  static int opponentCitadel(int color) =>
      color == white ? Squares.citadelBlack : Squares.citadelWhite;

  static int pawnOfPawnsHomeSq(int color) =>
      color == white ? Squares.f3 : Squares.f8;
}

/// Piece kinds (1..23). 0 represents an empty square.
abstract final class PieceKind {
  static const int none = 0;

  // 12 non-pawn piece types (in Section 2.2 table order).
  static const int king = 1; // K - Şah
  static const int prince = 2; // P - Şehzade
  static const int adventitiousKing = 3; // A - Yapma Şah
  static const int ferz = 4; // G - Ferz
  static const int vizier = 5; // V - Vezir
  static const int rook = 6; // R - Kale
  static const int knight = 7; // N - At
  static const int picket = 8; // T - Öncü (Talia)
  static const int giraffe = 9; // Z - Zürafa
  static const int elephant = 10; // E - Fil
  static const int camel = 11; // C - Deve
  static const int warEngine = 12; // W - Mancınık (Debbabe)

  // 11 pawn types.
  static const int pawnKing = 13; // 'K -> promotes to P
  static const int pawnFerz = 14; // 'G -> G
  static const int pawnVizier = 15; // 'V -> V
  static const int pawnRook = 16; // 'R -> R
  static const int pawnKnight = 17; // 'N -> N
  static const int pawnPicket = 18; // 'T -> T
  static const int pawnGiraffe = 19; // 'Z -> Z
  static const int pawnElephant = 20; // 'E -> E
  static const int pawnCamel = 21; // 'C -> C
  static const int pawnWarEngine = 22; // 'W -> W
  static const int pawnOfPawns = 23; // 'X -> special 3-arrival pawn

  static const int count = 24;

  static const List<int> allNonPawns = <int>[
    king,
    prince,
    adventitiousKing,
    ferz,
    vizier,
    rook,
    knight,
    picket,
    giraffe,
    elephant,
    camel,
    warEngine,
  ];

  static const List<int> allPawns = <int>[
    pawnKing,
    pawnFerz,
    pawnVizier,
    pawnRook,
    pawnKnight,
    pawnPicket,
    pawnGiraffe,
    pawnElephant,
    pawnCamel,
    pawnWarEngine,
    pawnOfPawns,
  ];

  static bool isRoyal(int kind) =>
      kind == king || kind == prince || kind == adventitiousKing;

  static bool isPawn(int kind) => kind >= pawnKing && kind <= pawnOfPawns;

  /// Rank order of royal pieces: K(3) > P(2) > A(1), non-royal = 0.
  static int royalRank(int kind) {
    switch (kind) {
      case king:
        return 3;
      case prince:
        return 2;
      case adventitiousKing:
        return 1;
      default:
        return 0;
    }
  }

  /// Target promotion piece kind for standard pawns (excluding pawnOfPawns).
  static int promotionTarget(int pawnKind) {
    switch (pawnKind) {
      case pawnKing:
        return prince;
      case pawnFerz:
        return ferz;
      case pawnVizier:
        return vizier;
      case pawnRook:
        return rook;
      case pawnKnight:
        return knight;
      case pawnPicket:
        return picket;
      case pawnGiraffe:
        return giraffe;
      case pawnElephant:
        return elephant;
      case pawnCamel:
        return camel;
      case pawnWarEngine:
        return warEngine;
      case pawnOfPawns:
        return adventitiousKing;
      default:
        return none;
    }
  }

  /// Turkish notation symbol from Section 4.
  static String turkishSymbol(int kind) {
    switch (kind) {
      case king:
        return 'Ş';
      case prince:
        return 'Şz';
      case adventitiousKing:
        return 'YŞ';
      case ferz:
        return 'Fz';
      case vizier:
        return 'V';
      case rook:
        return 'K';
      case knight:
        return 'A';
      case picket:
        return 'Ö';
      case giraffe:
        return 'Z';
      case elephant:
        return 'F';
      case camel:
        return 'D';
      case warEngine:
        return 'M';
      case pawnKing:
        return 'pŞz';
      case pawnFerz:
        return 'pFz';
      case pawnVizier:
        return 'pV';
      case pawnRook:
        return 'pK';
      case pawnKnight:
        return 'pA';
      case pawnPicket:
        return 'pÖ';
      case pawnGiraffe:
        return 'pZ';
      case pawnElephant:
        return 'pF';
      case pawnCamel:
        return 'pD';
      case pawnWarEngine:
        return 'pM';
      case pawnOfPawns:
        return 'pp';
      default:
        return '';
    }
  }

  /// Single uppercase TFEN letter (without leading `'` for pawns).
  static String tfenLetter(int kind) {
    switch (kind) {
      case king:
      case pawnKing:
        return 'K';
      case prince:
        return 'P';
      case adventitiousKing:
        return 'A';
      case ferz:
      case pawnFerz:
        return 'G';
      case vizier:
      case pawnVizier:
        return 'V';
      case rook:
      case pawnRook:
        return 'R';
      case knight:
      case pawnKnight:
        return 'N';
      case picket:
      case pawnPicket:
        return 'T';
      case giraffe:
      case pawnGiraffe:
        return 'Z';
      case elephant:
      case pawnElephant:
        return 'E';
      case camel:
      case pawnCamel:
        return 'C';
      case warEngine:
      case pawnWarEngine:
        return 'W';
      case pawnOfPawns:
        return 'X';
      default:
        throw ArgumentError('Unknown piece kind: $kind');
    }
  }
}

/// Compact byte encoding for a piece on a square:
/// `0` = empty, bits `0..4` = [PieceKind], bit `5` (`0x20`) = [PieceColor].
abstract final class Piece {
  static const int empty = 0;
  static const int _colorBit = 0x20;
  static const int _kindMask = 0x1F;
  static const int maxCode = 64;

  static int make(int color, int kind) =>
      kind == 0 ? 0 : (kind | (color == PieceColor.black ? _colorBit : 0));

  static int kind(int piece) => piece & _kindMask;

  static int color(int piece) => (piece & _colorBit) >> 5;

  static bool isWhite(int piece) => piece != 0 && (piece & _colorBit) == 0;

  static bool isBlack(int piece) => (piece & _colorBit) != 0;

  static bool isRoyal(int piece) => PieceKind.isRoyal(piece & _kindMask);

  static bool isPawn(int piece) => PieceKind.isPawn(piece & _kindMask);

  static bool isPawnOfPawns(int piece) =>
      (piece & _kindMask) == PieceKind.pawnOfPawns;

  /// A Pawn of Pawns sitting on its own last rank is a waiting pawn.
  static bool isWaitingPawn(int piece, int sq) {
    if ((piece & _kindMask) != PieceKind.pawnOfPawns) return false;
    if (!Squares.isOnMainBoard(sq)) return false;
    return Squares.rank(sq) == PieceColor.lastRank(color(piece));
  }

  static int flipColor(int piece) => piece == 0 ? 0 : (piece ^ _colorBit);

  static String toTfen(int piece) {
    if (piece == 0) return '';
    final k = kind(piece);
    final letter = PieceKind.tfenLetter(k);
    final cased = isBlack(piece) ? letter.toLowerCase() : letter;
    return PieceKind.isPawn(k) ? "'$cased" : cased;
  }

  static int fromTfenChar(String ch, {required bool isPawn}) {
    final upper = ch.toUpperCase();
    final isBlack = ch != upper;
    final c = isBlack ? PieceColor.black : PieceColor.white;
    if (isPawn) {
      switch (upper) {
        case 'K':
          return make(c, PieceKind.pawnKing);
        case 'G':
          return make(c, PieceKind.pawnFerz);
        case 'V':
          return make(c, PieceKind.pawnVizier);
        case 'R':
          return make(c, PieceKind.pawnRook);
        case 'N':
          return make(c, PieceKind.pawnKnight);
        case 'T':
          return make(c, PieceKind.pawnPicket);
        case 'Z':
          return make(c, PieceKind.pawnGiraffe);
        case 'E':
          return make(c, PieceKind.pawnElephant);
        case 'C':
          return make(c, PieceKind.pawnCamel);
        case 'W':
          return make(c, PieceKind.pawnWarEngine);
        case 'X':
          return make(c, PieceKind.pawnOfPawns);
        default:
          throw FormatException("Unknown TFEN pawn: '$ch");
      }
    } else {
      switch (upper) {
        case 'K':
          return make(c, PieceKind.king);
        case 'P':
          return make(c, PieceKind.prince);
        case 'A':
          return make(c, PieceKind.adventitiousKing);
        case 'G':
          return make(c, PieceKind.ferz);
        case 'V':
          return make(c, PieceKind.vizier);
        case 'R':
          return make(c, PieceKind.rook);
        case 'N':
          return make(c, PieceKind.knight);
        case 'T':
          return make(c, PieceKind.picket);
        case 'Z':
          return make(c, PieceKind.giraffe);
        case 'E':
          return make(c, PieceKind.elephant);
        case 'C':
          return make(c, PieceKind.camel);
        case 'W':
          return make(c, PieceKind.warEngine);
        default:
          throw FormatException('Unknown TFEN piece: $ch');
      }
    }
  }
}
