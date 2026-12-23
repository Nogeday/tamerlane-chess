import '../ai/ai.dart';
import '../engine/engine.dart';

/// All Turkish user-facing UI strings for Timur Satrancı.
abstract final class StringsTr {
  static const String appTitle = 'Timur Satrancı';
  static const String appSubtitle = '11×10 Tarihsel Büyük Satranç';

  // Main menu
  static const String menuContinue = 'Devam Et';
  static const String menuVsAi = 'Yapay Zekaya Karşı';
  static const String menuTwoPlayer = 'İki Kişilik';
  static const String menuRules = 'Kurallar ve Taşlar';
  static const String menuSettings = 'Ayarlar';

  // New game screen
  static const String newGameTitle = 'Yeni Oyun';
  static const String modeLabel = 'Oyun Biçimi';
  static const String difficultyLabel = 'Zorluk Seviyesi';
  static const String colorLabel = 'Taraf Seçimi';
  static const String colorWhite = 'Beyaz';
  static const String colorBlack = 'Siyah';
  static const String colorRandom = 'Rastgele';
  static const String kingExchangeLabel = 'Şah Değişimi';
  static const String kingExchangeSubtitle =
      'Tek şah kaldığında oyun boyunca 1 kez kendi taşınla yer değiştirme hakkı.';
  static const String autoFlipLabel = 'Her hamlede tahtayı döndür';
  static const String autoFlipSubtitle =
      'İki kişilik oyunda sıradaki oyuncuya göre tahtayı çevirir.';
  static const String startGame = 'Oyunu Başlat';

  // Difficulty names
  static String difficultyName(AiDifficulty d) {
    switch (d) {
      case AiDifficulty.easy:
        return 'Kolay';
      case AiDifficulty.medium:
        return 'Orta';
      case AiDifficulty.hard:
        return 'Zor';
    }
  }

  static String difficultyDescription(AiDifficulty d) {
    switch (d) {
      case AiDifficulty.easy:
        return 'Derinlik 2, rahat tempo';
      case AiDifficulty.medium:
        return 'Derinlik 3 ve taktik arama';
      case AiDifficulty.hard:
        return 'Zaman sınırına kadar derin arama';
    }
  }

  // Game screen
  static const String whiteTurn = 'Sıra: Beyaz';
  static const String blackTurn = 'Sıra: Siyah';
  static const String aiThinking = 'Yapay zeka düşünüyor...';
  static const String inCheckBanner = 'Şah!';
  static const String backupRoyalStatus = 'Yedek şah var, şah çekme geçersiz';
  static const String kingExchangeButton = 'Şah Değişimi';
  static const String kingExchangeCancel = 'Değişimden Vazgeç';
  static const String kingExchangePrompt =
      'Çift halkalı taşlardan birini seçin.';
  static const String waitingPawnHint =
      'Bekleyen piyon hazır: yerleştirmek için ona dokunun.';
  static const String capturedLabel = 'Alınan Taşlar';
  static const String moveListLabel = 'Hamleler';
  static const String noMovesYet = 'Henüz hamle yapılmadı.';
  static const String undoButton = 'Geri Al';
  static const String flipButton = 'Çevir';
  static const String menuTooltip = 'Oyun Menüsü';
  static const String offerDraw = 'Beraberlik Teklif Et';
  static const String resign = 'Terk Et';
  static const String newGameAction = 'Yeni Oyun';
  static const String zoomResetHint = 'Çift dokunuş: 1×';
  static const String viewBoard = 'Tahtaya bak';
  static const String mainMenu = 'Ana Menü';
  static const String confirm = 'Onayla';
  static const String cancel = 'Vazgeç';
  static const String continueAction = 'Devam Et';
  static const String accept = 'Kabul Et';
  static const String decline = 'Reddet';

  // Dialogs & notices
  static const String citadelSheetTitle = 'Hisar\'a Giriş';
  static const String citadelSheetSubtitle =
      'Rakip Hisar\'a giriyorsunuz. Ne yapmak istersiniz?';
  static const String citadelEndDraw = 'Berabere bitir';
  static String citadelSwapWith(String pieceName, String sqName) =>
      '$pieceName ile yer değiştir ($sqName)';

  static const String ownPieceRemovalTitle = 'Kendi Taşın Kalkacak';
  static const String ownPieceRemovalBody =
      'Bu karedeki kendi taşın kalkacak. Hamleyi onaylıyor musun?';
  static String secondArrivalOwnRemovalBody(String homeSq, String pieceName) =>
      'İkinci varışta piyon $homeSq karesine geçecek ve oradaki kendi $pieceName taşın kalkacak. Onaylıyor musun?';

  static const String kingExchangeConfirmTitle = 'Şah Değişimi Onayı';
  static String kingExchangeConfirmBody(String partnerName, String sqName) =>
      'Şah ile $sqName karesindeki $partnerName yer değiştirecek. Bu hak oyun boyunca yalnızca bir kez kullanılabilir.';

  static const String resignConfirmTitle = 'Oyunu Terk Et';
  static const String resignConfirmBody =
      'Oyunu terk etmek istediğine emin misin?';

  static const String drawOfferTwoPlayerTitle = 'Beraberlik Teklifi';
  static const String drawOfferTwoPlayerBody =
      'Rakibin beraberlik teklif ediyor. Kabul ediyor musun?';
  static const String drawOfferAccepted =
      'Yapay zeka beraberlik teklifini kabul etti.';
  static const String drawOfferDeclined =
      'Yapay zeka beraberlik teklifini reddetti.';

  static String royalCapturedNotice(String pieceName, int remaining) {
    if (remaining == 1) {
      return '$pieceName alındı! Tek şah soyu taş kaldı, şah çekme geçerli.';
    }
    return '$pieceName alındı! Hâlâ yedek şah var.';
  }

  // Outcomes
  static String outcomeTitle(GameOutcome outcome) {
    switch (outcome.status) {
      case GameStatus.whiteWins:
        return 'Beyaz Kazandı';
      case GameStatus.blackWins:
        return 'Siyah Kazandı';
      case GameStatus.draw:
        return 'Berabere';
      case GameStatus.ongoing:
        return '';
    }
  }

  static String outcomeReason(GameEndReason reason) {
    switch (reason) {
      case GameEndReason.checkmate:
        return 'Mat ile oyun sona erdi.';
      case GameEndReason.stalemate:
        return 'Pat! Timur Satrancı\'nda pat edilen taraf kaybeder.';
      case GameEndReason.citadelDraw:
        return 'Hisar beraberliği ile oyun sona erdi.';
      case GameEndReason.threefoldRepetition:
        return 'Aynı konum 3 kez oluştu (modern beraberlik).';
      case GameEndReason.fiftyMoveRule:
        return '100 yarım hamle taş alınmadan ve piyon oynanmadan geçti.';
      case GameEndReason.agreement:
        return 'Oyuncuların anlaşması ile berabere.';
      case GameEndReason.resignation:
        return 'Terk ile oyun sona erdi.';
      case GameEndReason.none:
        return '';
    }
  }

  // Piece names
  static String pieceName(int kind) {
    switch (kind) {
      case PieceKind.king:
        return 'Şah';
      case PieceKind.prince:
        return 'Şehzade';
      case PieceKind.adventitiousKing:
        return 'Yapma Şah';
      case PieceKind.ferz:
        return 'Ferz';
      case PieceKind.vizier:
        return 'Vezir';
      case PieceKind.rook:
        return 'Kale';
      case PieceKind.knight:
        return 'At';
      case PieceKind.picket:
        return 'Öncü';
      case PieceKind.giraffe:
        return 'Zürafa';
      case PieceKind.elephant:
        return 'Fil';
      case PieceKind.camel:
        return 'Deve';
      case PieceKind.warEngine:
        return 'Mancınık';
      case PieceKind.pawnKing:
        return 'Şah Piyonu';
      case PieceKind.pawnFerz:
        return 'Ferz Piyonu';
      case PieceKind.pawnVizier:
        return 'Vezir Piyonu';
      case PieceKind.pawnRook:
        return 'Kale Piyonu';
      case PieceKind.pawnKnight:
        return 'At Piyonu';
      case PieceKind.pawnPicket:
        return 'Öncü Piyonu';
      case PieceKind.pawnGiraffe:
        return 'Zürafa Piyonu';
      case PieceKind.pawnElephant:
        return 'Fil Piyonu';
      case PieceKind.pawnCamel:
        return 'Deve Piyonu';
      case PieceKind.pawnWarEngine:
        return 'Mancınık Piyonu';
      case PieceKind.pawnOfPawns:
        return 'Piyonların Piyonu';
      default:
        return '';
    }
  }

  static String colorName(int color) =>
      color == PieceColor.white ? colorWhite : colorBlack;

  static String squareSemantics(int sq, int piece) {
    final sqName = sq == Squares.citadelWhite
        ? 'wc, Beyaz Hisarı'
        : sq == Squares.citadelBlack
        ? 'bc, Siyah Hisarı'
        : Squares.name(sq);
    if (piece == 0) return '$sqName, boş';
    final side = colorName(Piece.color(piece));
    final name = pieceName(Piece.kind(piece));
    if (Piece.isWaitingPawn(piece, sq)) {
      return '$sqName, $side $name (bekleyen)';
    }
    return '$sqName, $side $name';
  }

  // Piece card descriptions
  static const String pieceCardDiagramTitle = 'Hareket Diyagramı';
  static const String pieceCardSpecialTitle = 'Özel Kural';
  static const String pieceCardModernNoteTitle = 'Modern Satrançtan Farkı';

  static String pieceMovementSummary(int kind) {
    switch (kind) {
      case PieceKind.king:
        return 'Her yöne 1 kare gider. En yüksek rütbeli şah soyu taştır; boş rakip Hisar\'a girebilir.';
      case PieceKind.prince:
        return 'Şah gibi her yöne 1 kare gider. Şah Piyonu son yataya ulaşınca Şehzade doğar.';
      case PieceKind.adventitiousKing:
        return 'Şah gibi her yöne 1 kare gider. Kendi Hisar\'ına girebilen tek taştır; Piyonların Piyonu\'nun 3. varışında doğar.';
      case PieceKind.ferz:
        return 'Çapraz 1 kare gider.';
      case PieceKind.vizier:
        return 'Yatay veya dikey 1 kare gider.';
      case PieceKind.rook:
        return 'Yatay veya dikey istediği kadar kare gider, taş atlayamaz.';
      case PieceKind.knight:
        return '2+1 L biçiminde gider, taşların üzerinden atlar.';
      case PieceKind.picket:
        return 'Çapraz istediği kadar ama en az 2 kare gider. İlk çapraz kare boş olmalıdır ve orada duramaz.';
      case PieceKind.giraffe:
        return 'Önce 1 kare çapraz, ardından dışa doğru düz en az 3 kare gider. Aradaki tüm kareler boş olmalıdır.';
      case PieceKind.elephant:
        return 'Çapraz tam 2 kare gider, aradaki taşın üzerinden atlar.';
      case PieceKind.camel:
        return '3+1 L biçiminde gider, taşların üzerinden atlar.';
      case PieceKind.warEngine:
        return 'Yatay veya dikey tam 2 kare gider, aradaki taşın üzerinden atlar.';
      case PieceKind.pawnOfPawns:
        return '1 kare düz ilerler, 1 kare çapraz alır. 1. varışta bekleyen piyon olur, 2. varışta f3/f8 karesine döner, 3. varışta Yapma Şah olur.';
      default:
        final promo = PieceKind.promotionTarget(kind);
        return '1 kare düz ilerler, 1 kare çapraz ileri alır. Son yataya varınca seçim sorulmadan ${pieceName(promo)} taşına dönüşür.';
    }
  }

  /// Required 1-sentence note differentiating Vizier & Elephant from modern chess.
  static String? modernChessDifference(int kind) {
    switch (kind) {
      case PieceKind.vizier:
      case PieceKind.pawnVizier:
        return 'Modern satrançtaki Vezir\'in aksine yalnızca yatay veya dikey 1 kare gider.';
      case PieceKind.elephant:
      case PieceKind.pawnElephant:
        return 'Modern satrançtaki Fil\'in aksine uzun çapraz kaymaz; aradaki taşı atlayarak çapraz tam 2 kare gider.';
      default:
        return null;
    }
  }

  // Rules screen
  static const String rulesTab = 'Kurallar';
  static const String piecesTab = 'Taşlar ve Deneme';
  static const String appInterpretationBadge = 'Bu uygulamanın yorumu';
  static const String sandboxHint =
      'Bir taş seçip deneme tahtasında hareket ettirebilirsiniz. Taşlara uzun basarak bilgi kartını açın.';
  static const String sandboxReset = 'Sıfırla';

  // Settings & Stats screen
  static const String settingsTitle = 'Ayarlar ve İstatistik';
  static const String preferencesSection = 'Tercihler';
  static const String soundSetting = 'Ses efektleri';
  static const String soundSubtitle = 'Hamle, alma, şah ve oyun sonu sesleri';
  static const String hapticsSetting = 'Titreşim';
  static const String hapticsSubtitle = 'Hamlede hafif, almada orta titreşim';
  static const String boardPatternSetting = 'Tahta deseni';
  static const String boardCheckered = 'Damalı';
  static const String boardPlain = 'Tek renk (tarihsel)';
  static const String modernDrawSetting = 'Modern beraberlik kuralları';
  static const String modernDrawSubtitle =
      'Aynı konumun 3 kez oluşması veya 100 yarım hamle kuralı (tarihsel oyunda kapalıdır).';
  static const String statsSection = 'Yapay Zeka İstatistikleri';
  static const String statsWin = 'G';
  static const String statsDraw = 'B';
  static const String statsLoss = 'M';
  static const String resetStats = 'İstatistikleri Sıfırla';
  static const String resetStatsConfirm =
      'Tüm seviye istatistikleri sıfırlanacak. Devam edilsin mi?';
}
