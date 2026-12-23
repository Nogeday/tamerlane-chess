import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../pieces/piece_painter.dart';
import '../strings_tr.dart';
import '../theme.dart';
import '../widgets/piece_info_sheet.dart';
import '../widgets/tamerlane_board.dart';

class RulesScreen extends StatefulWidget {
  const RulesScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> {
  late int _tab; // 0 = rules, 1 = piece sandbox
  int _sandboxKind = PieceKind.giraffe;
  late Position _sandboxPos;
  int? _sandboxSelected;
  Map<int, TargetHighlightKind> _sandboxHighlights =
      const <int, TargetHighlightKind>{};

  static const List<int> _showcaseKinds = <int>[
    PieceKind.king,
    PieceKind.prince,
    PieceKind.adventitiousKing,
    PieceKind.ferz,
    PieceKind.vizier,
    PieceKind.rook,
    PieceKind.knight,
    PieceKind.picket,
    PieceKind.giraffe,
    PieceKind.elephant,
    PieceKind.camel,
    PieceKind.warEngine,
    PieceKind.pawnRook,
    PieceKind.pawnOfPawns,
  ];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _resetSandbox(_sandboxKind);
  }

  void _resetSandbox(int kind) {
    _sandboxKind = kind;
    final pos = Position.empty(allowKingExchange: false);
    final origin = Squares.parse('f5');
    pos.setPiece(origin, Piece.make(PieceColor.white, kind));
    if (!PieceKind.isRoyal(kind)) {
      pos.setPiece(
        Squares.parse('a1'),
        Piece.make(PieceColor.white, PieceKind.king),
      );
    }
    pos.setPiece(
      Squares.parse('k1'),
      Piece.make(PieceColor.black, PieceKind.king),
    );

    // For pawns, place two enemy targets diagonally ahead so captures are also testable.
    if (PieceKind.isPawn(kind)) {
      pos.setPiece(
        Squares.parse('e6'),
        Piece.make(PieceColor.black, PieceKind.ferz),
      );
      pos.setPiece(
        Squares.parse('g6'),
        Piece.make(PieceColor.black, PieceKind.vizier),
      );
    }

    pos.rebuildDerivedState();
    _sandboxPos = pos;
    _selectSandboxSquare(origin);
  }

  void _selectSandboxSquare(int sq) {
    final highlights = <int, TargetHighlightKind>{};
    for (final m in _sandboxPos.generateLegalMoves()) {
      if (Move.from(m) != sq) continue;
      final dst = Move.to(m);
      highlights[dst] = _sandboxPos.board[dst] != Piece.empty
          ? TargetHighlightKind.capture
          : TargetHighlightKind.quiet;
    }
    _sandboxSelected = highlights.isEmpty ? null : sq;
    _sandboxHighlights = highlights;
  }

  void _onSandboxTap(int sq) {
    final selected = _sandboxSelected;
    if (selected != null && _sandboxHighlights.containsKey(sq)) {
      final matching = _sandboxPos
          .generateLegalMoves()
          .where((m) => Move.from(m) == selected && Move.to(m) == sq)
          .toList();
      if (matching.isNotEmpty) {
        setState(() {
          _sandboxPos.makeMove(matching.first);
          // Keep white's turn in sandbox so the user can move freely.
          _sandboxPos.sideToMove = PieceColor.white;
          _sandboxPos.rebuildDerivedState();
          final movedSq =
              Move.type(matching.first) == MoveType.secondArrivalTeleport
              ? Move.aux(matching.first)
              : sq;
          _selectSandboxSquare(movedSq);
        });
        return;
      }
    }
    final p = _sandboxPos.board[sq];
    if (p != Piece.empty && Piece.isWhite(p)) {
      setState(() => _selectSandboxSquare(sq));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(StringsTr.menuRules)),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _TabButton(
                      label: StringsTr.rulesTab,
                      selected: _tab == 0,
                      onTap: () => setState(() => _tab = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TabButton(
                      label: StringsTr.piecesTab,
                      selected: _tab == 1,
                      onTap: () => setState(() => _tab = 1),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: _tab == 0 ? _buildRulesTab() : _buildPiecesSandboxTab(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRulesTab() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: const <Widget>[
              _RuleCard(
                title: 'Tahta ve Hisarlar',
                items: <_RuleItem>[
                  _RuleItem(
                    text: 'Tahta 11 sütun (a–k) ve 10 yataydan (1–10) oluşur. Sağda k2 yanında Beyaz\'ın Hisarı (wc), solda a9 yanında Siyah\'ın Hisarı (bc) yer alır.',
                  ),
                  _RuleItem(
                    text: 'Beyaz 1. yatay tarafındadır ve oyuna başlar.',
                    isInterpretation: true,
                  ),
                  _RuleItem(
                    text: 'Hisarlar yalnızca şah soyu taşlar içindir; diğer taşlar Hisar\'a giremez, içinden geçemez ve orayı tehdit edemez.',
                  ),
                ],
              ),
              SizedBox(height: 12),
              _RuleCard(
                title: 'Dizilim ve Genel Hareket',
                items: <_RuleItem>[
                  _RuleItem(
                    text: 'Her taraf 28 taşla başlar. Siyah\'ın dizilimi Beyaz\'ınkinin 180° döndürülmüş halidir; iki oyuncunun da Veziri kendi Şah\'ının sağındadır.',
                  ),
                  _RuleItem(
                    text: 'Rok, geçerken alma ve piyonun ilk hamlede iki kare ilerlemesi yoktur. Piyon dışındaki tüm taşlar yürüdüğü gibi alır.',
                  ),
                ],
              ),
              SizedBox(height: 12),
              _RuleCard(
                title: 'Piyonlar ve Terfi',
                items: <_RuleItem>[
                  _RuleItem(
                    text: 'Piyonlar 1 kare düz yürür ve 1 kare çapraz ileri alır. Son yataya (Beyaz için 10, Siyah için 1) varan piyon aynı hamlede kendi adındaki taşa dönüşür.',
                  ),
                  _RuleItem(
                    text: 'Şah Piyonu son yatayda Şehzade olur. Piyonların Piyonu ise üç aşamalı özel kurala tabidir.',
                  ),
                ],
              ),
              SizedBox(height: 12),
              _RuleCard(
                title: 'Piyonların Piyonu (pp)',
                items: <_RuleItem>[
                  _RuleItem(
                    text: '1. varış: Son yatayda bekleyen piyon olur. Oynayamaz, tehdit etmez ve alınamaz; fakat bulunduğu kareyi kapatır. Sahibi sonraki bir turunda normal hamle yerine onu yerleştirebilir; yerleştirme isteğe bağlıdır ve bir hamle sayılır.',
                    isInterpretation: true,
                  ),
                  _RuleItem(
                    text: 'Yerleştirme karesi Hisar veya kendi son yatayı olamaz; boş ya da şah soyu olmayan (ve rakibin bekleyen piyonu olmayan) bir taşla dolu olabilir. O kareden iki çapraz ileri karede iki rakip taş (çatal) ya da kaçamayan tek bir rakip taş bulunmalıdır.',
                  ),
                  _RuleItem(
                    text: '"Kaçamaz", yerleştirmeden sonra o taşın kendi hareketiyle yapabileceği hiçbir yasal hamle olmaması demektir (Hisar hamleleri dahil, Şah Değişimi hariç).',
                    isInterpretation: true,
                  ),
                  _RuleItem(
                    text: '2. varış: Aynı hamlede f3 (Beyaz) veya f8 (Siyah) karesine geçer; oradaki şah soyu olmayan taş, kendi taşı bile olsa kalkar. Orada şah soyu taş varsa hamle yasal değildir.',
                    isInterpretation: true,
                  ),
                  _RuleItem(text: '3. varış: Vardığı karede Yapma Şah olur.'),
                ],
              ),
              SizedBox(height: 12),
              _RuleCard(
                title: 'Şah Soyu, Şah Çekme ve Hisar',
                items: <_RuleItem>[
                  _RuleItem(
                    text: 'Şah soyu taşlar rütbe sırasıyla Şah, Şehzade ve Yapma Şah\'tır. İki veya üç şah soyu taşı olan taraf için şah çekme kuralı işlemez; tek şah soyu taş kaldığında o taş Şah sayılır ve alınamaz.',
                  ),
                  _RuleItem(
                    text: 'Yasallık hamleden sonraki duruma göre denetlenir; örneğin şah çekilmişken Şah Piyonu\'nu terfi ettirip Şehzade çıkarmak yasaldır.',
                    isInterpretation: true,
                  ),
                  _RuleItem(
                    text: 'Hisar\'da duran taş (Yapma Şah ve Şehzade dahil) alınamaz ve tehdit altında sayılmaz; kendisi ise komşu üç kareyi tehdit eder ve çıkabilir.',
                    isInterpretation: true,
                  ),
                  _RuleItem(
                    text: 'Boş rakip Hisar\'a yalnızca tahtadaki en yüksek rütbeli şah soyu taş girebilir. Başka şah soyu taş yoksa oyun berabere biter; varsa oyuncu beraberlik ya da oyun boyunca 1 kez Hisar takası seçebilir. Kendi Hisarı\'na yalnızca Yapma Şah girebilir.',
                  ),
                  _RuleItem(
                    text: 'Bir tarafın tek kalan şah soyu taşı rakip Hisar\'da duruyorsa oyun berabere biter.',
                    isInterpretation: true,
                  ),
                ],
              ),
              SizedBox(height: 12),
              _RuleCard(
                title: 'Şah Değişimi ve Oyun Sonu',
                items: <_RuleItem>[
                  _RuleItem(
                    text: 'Şah Değişimi (ayarlardan açılıp kapatılabilir): Tek kalan şah soyu taş, şah çekilmişken veya başka yasal hamlesi yokken, oyun boyunca 1 kez kendi taşlarından biriyle (bekleyen piyon hariç) yer değiştirebilir.',
                  ),
                  _RuleItem(
                    text: 'Şah Değişimi ile bir piyon kendi son yatayına konamaz.',
                    isInterpretation: true,
                  ),
                  _RuleItem(
                    text: 'Mat edilen taraf kaybeder. Pat durumunda da pat edilen taraf kaybeder, pat eden kazanır. Tek kalan Şah kaybetmiş sayılmaz, Hisar\'a kaçabilir.',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPiecesSandboxTab() {
    final piece = Piece.make(PieceColor.white, _sandboxKind);
    final modernNote = StringsTr.modernChessDifference(_sandboxKind);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide =
            constraints.maxWidth >= 760 &&
            constraints.maxWidth > constraints.maxHeight;

        final selectorAndInfo = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _showcaseKinds.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, idx) {
                  final k = _showcaseKinds[idx];
                  final selected = k == _sandboxKind;
                  return InkWell(
                    onTap: () => setState(() => _resetSandbox(k)),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.surfaceRaised
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                        border: Border.all(
                          color: selected ? AppColors.accent : AppColors.border,
                          width: selected ? 1.6 : 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          TamerlanePieceWidget(
                            piece: Piece.make(PieceColor.white, k),
                            size: 24,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            StringsTr.pieceName(k),
                            style: AppTheme.bodyStyle(
                              size: 13,
                              weight: selected ? 600 : 400,
                              color: selected
                                  ? AppColors.accent
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radius),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${StringsTr.pieceName(_sandboxKind)} (${PieceKind.turkishSymbol(_sandboxKind)})',
                          style: AppTheme.headingStyle(size: 18, weight: 700),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            setState(() => _resetSandbox(_sandboxKind)),
                        child: const Text(StringsTr.sandboxReset),
                      ),
                    ],
                  ),
                  Text(
                    StringsTr.pieceMovementSummary(_sandboxKind),
                    style: AppTheme.bodyStyle(size: 13, height: 1.4),
                  ),
                  if (modernNote != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      modernNote,
                      style: AppTheme.bodyStyle(
                        size: 12,
                        weight: 500,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    StringsTr.sandboxHint,
                    style: AppTheme.bodyStyle(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final board = TamerlaneBoard(
          position: _sandboxPos,
          flipped: false,
          checkered: true,
          selectedSquare: _sandboxSelected,
          highlights: _sandboxHighlights,
          lastMoveFrom: null,
          lastMoveTo: null,
          checkedSquare: null,
          interactive: true,
          onSquareTap: _onSandboxTap,
          onDirectMove: (fromSq, toSq) {
            _sandboxSelected = fromSq;
            _onSandboxTap(toSq);
          },
          onPieceLongPress: (sq, p) {
            showPieceInfoSheet(context, piece: p);
          },
        );

        if (isWide) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Expanded(flex: 6, child: board),
                const SizedBox(width: 16),
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        selectorAndInfo,
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () =>
                              showPieceInfoSheet(context, piece: piece),
                          child: const Text(StringsTr.pieceCardDiagramTitle),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: <Widget>[
              selectorAndInfo,
              const SizedBox(height: 10),
              Expanded(child: board),
            ],
          ),
        );
      },
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTheme.bodyStyle(
            size: 14,
            weight: 600,
            color: selected ? AppColors.background : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _RuleItem {
  const _RuleItem({required this.text, this.isInterpretation = false});

  final String text;
  final bool isInterpretation;
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.title, required this.items});

  final String title;
  final List<_RuleItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: AppTheme.headingStyle(size: 19, weight: 700)),
          const SizedBox(height: 10),
          for (int i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            Text(
              items[i].text,
              style: AppTheme.bodyStyle(size: 14, height: 1.45),
            ),
            if (items[i].isInterpretation) ...<Widget>[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.7),
                  ),
                ),
                child: Text(
                  StringsTr.appInterpretationBadge,
                  style: AppTheme.bodyStyle(
                    size: 11,
                    weight: 600,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
