import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/saved_game.dart';
import '../../engine/engine.dart';
import '../pieces/piece_painter.dart';
import '../providers.dart';
import '../strings_tr.dart';
import '../theme.dart';
import '../widgets/piece_info_sheet.dart';
import '../widgets/tamerlane_board.dart';
import 'new_game_screen.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  final ScrollController _moveListController = ScrollController();
  int _lastShownNoticeSeq = 0;

  @override
  void dispose() {
    _moveListController.dispose();
    super.dispose();
  }

  void _scrollMovesToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_moveListController.hasClients) {
        _moveListController.animateTo(
          _moveListController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handlePrompt(PendingMovePrompt prompt) async {
    if (!mounted) return;
    final ctrl = ref.read(gameControllerProvider.notifier);

    switch (prompt) {
      case CitadelPrompt():
        final chosenMove = await showModalBottomSheet<int>(
          context: context,
          backgroundColor: AppColors.surface,
          builder: (sheetCtx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    StringsTr.citadelSheetTitle,
                    style: AppTheme.headingStyle(size: 20, weight: 700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    StringsTr.citadelSheetSubtitle,
                    style: AppTheme.bodyStyle(
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        Navigator.of(sheetCtx).pop(prompt.drawMove),
                    child: const Text(StringsTr.citadelEndDraw),
                  ),
                  for (final swap in prompt.swapMoves) ...<Widget>[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(swap.move),
                      child: Text(
                        StringsTr.citadelSwapWith(
                          StringsTr.pieceName(Piece.kind(swap.partnerPiece)),
                          Squares.name(swap.partnerSq),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    child: const Text(StringsTr.cancel),
                  ),
                ],
              ),
            ),
          ),
        );
        if (chosenMove != null && mounted) {
          ctrl.commitMove(chosenMove);
        }
        break;

      case OwnPieceRemovalPrompt():
        final body = prompt.isSecondArrival
            ? StringsTr.secondArrivalOwnRemovalBody(
                Squares.name(prompt.removedSq),
                StringsTr.pieceName(Piece.kind(prompt.removedPiece)),
              )
            : StringsTr.ownPieceRemovalBody;
        final ok = await showDialog<bool>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            title: const Text(StringsTr.ownPieceRemovalTitle),
            content: Text(body),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(false),
                child: const Text(StringsTr.cancel),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogCtx).pop(true),
                child: const Text(StringsTr.continueAction),
              ),
            ],
          ),
        );
        if (ok == true && mounted) {
          ctrl.commitMove(prompt.move);
        }
        break;

      case KingExchangePrompt():
        final ok = await showDialog<bool>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            title: const Text(StringsTr.kingExchangeConfirmTitle),
            content: Text(
              StringsTr.kingExchangeConfirmBody(
                StringsTr.pieceName(Piece.kind(prompt.partnerPiece)),
                Squares.name(prompt.partnerSq),
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(false),
                child: const Text(StringsTr.cancel),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogCtx).pop(true),
                child: const Text(StringsTr.confirm),
              ),
            ],
          ),
        );
        if (ok == true && mounted) {
          ctrl.commitMove(prompt.move);
        }
        break;
    }
  }

  Future<void> _onOfferDraw() async {
    final state = ref.read(gameControllerProvider);
    final ctrl = ref.read(gameControllerProvider.notifier);
    if (state.outcome.isGameOver) return;

    if (state.config.mode == GameMode.twoPlayer) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text(StringsTr.drawOfferTwoPlayerTitle),
          content: const Text(StringsTr.drawOfferTwoPlayerBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text(StringsTr.decline),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text(StringsTr.accept),
            ),
          ],
        ),
      );
      if (accepted == true && mounted) {
        await ctrl.agreeDraw();
      }
      return;
    }

    final accepted = await ctrl.offerDrawToAi();
    if (accepted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(StringsTr.drawOfferAccepted),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _onResign() async {
    final state = ref.read(gameControllerProvider);
    if (state.outcome.isGameOver) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text(StringsTr.resignConfirmTitle),
        content: const Text(StringsTr.resignConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text(StringsTr.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text(StringsTr.resign),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref.read(gameControllerProvider.notifier).resign();
    }
  }

  void _openNewGame() {
    final mode = ref.read(gameControllerProvider).config.mode;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => NewGameScreen(initialMode: mode)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider);
    final settings = ref.watch(settingsProvider);
    final ctrl = ref.read(gameControllerProvider.notifier);

    ref.listen<int>(gameControllerProvider.select((s) => s.moveLog.length), (
      prev,
      next,
    ) {
      if (prev != null && next > prev) {
        _scrollMovesToEnd();
      }
    });

    if (state.noticeSeq > _lastShownNoticeSeq && state.noticeText != null) {
      _lastShownNoticeSeq = state.noticeSeq;
      final text = state.noticeText!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(text),
              duration: const Duration(seconds: 3),
              backgroundColor: AppColors.surfaceRaised,
            ),
          );
      });
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await ctrl.suspendOnExit();
        if (!context.mounted) return;
        final nav = Navigator.of(context);
        if (nav.canPop()) {
          nav.pop();
        } else {
          nav.pushReplacementNamed('/');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: StringsTr.mainMenu,
            onPressed: () async {
              await ctrl.suspendOnExit();
              if (!context.mounted) return;
              final nav = Navigator.of(context);
              if (nav.canPop()) {
                nav.pop();
              } else {
                nav.pushReplacementNamed('/');
              }
            },
          ),
          title: Text(
            state.config.mode == GameMode.vsAi
                ? '${StringsTr.appTitle} • ${StringsTr.difficultyName(state.config.aiDifficulty)}'
                : StringsTr.appTitle,
            overflow: TextOverflow.ellipsis,
          ),
          actions: <Widget>[
            PopupMenuButton<String>(
              tooltip: StringsTr.menuTooltip,
              icon: const Icon(Icons.more_vert),
              color: AppColors.surface,
              onSelected: (value) {
                switch (value) {
                  case 'draw':
                    unawaited(_onOfferDraw());
                    break;
                  case 'resign':
                    unawaited(_onResign());
                    break;
                  case 'new':
                    _openNewGame();
                    break;
                }
              },
              itemBuilder: (context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'draw',
                  enabled: !state.outcome.isGameOver,
                  child: const Text(StringsTr.offerDraw),
                ),
                PopupMenuItem<String>(
                  value: 'resign',
                  enabled: !state.outcome.isGameOver,
                  child: const Text(StringsTr.resign),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'new',
                  child: Text(StringsTr.newGameAction),
                ),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: Stack(
            children: <Widget>[
              LayoutBuilder(
                builder: (context, constraints) {
                  final isLandscape =
                      constraints.maxWidth >= 720 &&
                      constraints.maxWidth > constraints.maxHeight;
                  if (isLandscape) {
                    return _buildLandscapeLayout(
                      context,
                      state,
                      settings.checkeredBoard,
                    );
                  }
                  return _buildPortraitLayout(
                    context,
                    state,
                    settings.checkeredBoard,
                  );
                },
              ),
              if (state.outcome.isGameOver && !state.gameOverOverlayDismissed)
                _GameOverModal(
                  outcome: state.outcome,
                  onViewBoard: ctrl.dismissGameOverOverlay,
                  onNewGame: _openNewGame,
                  onMainMenu: () {
                    final nav = Navigator.of(context);
                    if (nav.canPop()) {
                      nav.pop();
                    } else {
                      nav.pushReplacementNamed('/');
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBoard(GameUiState state, bool checkered) {
    final ctrl = ref.read(gameControllerProvider.notifier);
    return TamerlaneBoard(
      position: state.position,
      flipped: state.flipped,
      checkered: checkered,
      selectedSquare: state.selectedSquare,
      highlights: state.highlights,
      lastMoveFrom: state.lastMoveFrom,
      lastMoveTo: state.lastMoveTo,
      checkedSquare: state.checkedSquare,
      interactive: state.isHumanTurn,
      animatedFrom: state.animatedFrom,
      animatedTo: state.animatedTo,
      animatedPiece: state.animatedPiece,
      animationKey: state.animationKey,
      onSquareTap: (sq) {
        final prompt = ctrl.handleSquareTap(sq);
        if (prompt != null) {
          unawaited(_handlePrompt(prompt));
        }
      },
      onDirectMove: (fromSq, toSq) {
        final prompt = ctrl.handleDirectMove(fromSq, toSq);
        if (prompt != null) {
          unawaited(_handlePrompt(prompt));
        }
      },
      onPieceLongPress: (sq, piece) {
        unawaited(showPieceInfoSheet(context, piece: piece));
      },
    );
  }

  Widget _buildPortraitLayout(
    BuildContext context,
    GameUiState state,
    bool checkered,
  ) {
    final topCaptured = state.flipped
        ? state.capturedBlack
        : state.capturedWhite;
    final bottomCaptured = state.flipped
        ? state.capturedWhite
        : state.capturedBlack;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _StatusBar(state: state),
          const SizedBox(height: 6),
          _CapturedStrip(pieces: topCaptured),
          const SizedBox(height: 4),
          Expanded(flex: 6, child: _buildBoard(state, checkered)),
          const SizedBox(height: 4),
          _CapturedStrip(pieces: bottomCaptured),
          if (state.canKingExchange || state.kingExchangeMode) ...<Widget>[
            const SizedBox(height: 6),
            _KingExchangeBar(state: state),
          ],
          if (state.outcome.isGameOver &&
              state.gameOverOverlayDismissed) ...<Widget>[
            const SizedBox(height: 6),
            _DismissedResultStrip(
              outcome: state.outcome,
              onShowDetails: ref
                  .read(gameControllerProvider.notifier)
                  .showGameOverOverlay,
            ),
          ],
          const SizedBox(height: 6),
          SizedBox(
            height: 64,
            child: _MoveListBox(
              entries: state.moveLog,
              controller: _moveListController,
              horizontal: true,
            ),
          ),
          const SizedBox(height: 6),
          _ActionBar(state: state),
        ],
      ),
    );
  }

  Widget _buildLandscapeLayout(
    BuildContext context,
    GameUiState state,
    bool checkered,
  ) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Expanded(flex: 7, child: _buildBoard(state, checkered)),
          const SizedBox(width: 16),
          Expanded(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radius),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _StatusBar(state: state),
                  if (state.canKingExchange ||
                      state.kingExchangeMode) ...<Widget>[
                    const SizedBox(height: 10),
                    _KingExchangeBar(state: state),
                  ],
                  if (state.outcome.isGameOver &&
                      state.gameOverOverlayDismissed) ...<Widget>[
                    const SizedBox(height: 10),
                    _DismissedResultStrip(
                      outcome: state.outcome,
                      onShowDetails: ref
                          .read(gameControllerProvider.notifier)
                          .showGameOverOverlay,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    StringsTr.capturedLabel,
                    style: AppTheme.bodyStyle(
                      size: 12,
                      weight: 600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _CapturedStrip(pieces: state.capturedWhite),
                  const SizedBox(height: 4),
                  _CapturedStrip(pieces: state.capturedBlack),
                  const SizedBox(height: 12),
                  Text(
                    StringsTr.moveListLabel,
                    style: AppTheme.bodyStyle(
                      size: 12,
                      weight: 600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: _MoveListBox(
                      entries: state.moveLog,
                      controller: _moveListController,
                      horizontal: false,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ActionBar(state: state),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.state});

  final GameUiState state;

  @override
  Widget build(BuildContext context) {
    final pos = state.position;
    final turnLabel = pos.sideToMove == PieceColor.white
        ? StringsTr.whiteTurn
        : StringsTr.blackTurn;

    String primaryText;
    Color accentBorder = AppColors.border;
    Color indicatorColor = pos.sideToMove == PieceColor.white
        ? AppColors.whitePieceFill
        : AppColors.blackPieceFill;

    if (state.outcome.isGameOver) {
      primaryText = StringsTr.outcomeTitle(state.outcome);
      accentBorder = AppColors.accent;
    } else if (state.isAiThinking) {
      primaryText = StringsTr.aiThinking;
      accentBorder = AppColors.accent;
    } else if (state.checkedSquare != null) {
      primaryText = '$turnLabel • ${StringsTr.inCheckBanner}';
      accentBorder = AppColors.checkAlert;
    } else {
      primaryText = turnLabel;
    }

    String? secondaryText;
    if (!state.outcome.isGameOver) {
      if (state.kingExchangeMode) {
        secondaryText = StringsTr.kingExchangePrompt;
      } else if (state.sideHasBackupRoyal) {
        secondaryText = StringsTr.backupRoyalStatus;
      } else if (state.hasWaitingPawn) {
        secondaryText = StringsTr.waitingPawnHint;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: accentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: indicatorColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.textPrimary, width: 1.2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  primaryText,
                  style: AppTheme.bodyStyle(size: 14, weight: 600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (state.isAiThinking)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accent,
                  ),
                ),
            ],
          ),
          if (secondaryText != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              secondaryText,
              style: AppTheme.bodyStyle(
                size: 12,
                weight: 500,
                color: AppColors.accent,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KingExchangeBar extends ConsumerWidget {
  const _KingExchangeBar({required this.state});

  final GameUiState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(gameControllerProvider.notifier);
    if (state.kingExchangeMode) {
      return OutlinedButton.icon(
        onPressed: ctrl.toggleKingExchangeMode,
        icon: const Icon(Icons.close, size: 18),
        label: const Text(StringsTr.kingExchangeCancel),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.accent, width: 1.5),
          foregroundColor: AppColors.accent,
        ),
      );
    }
    return ElevatedButton.icon(
      onPressed: ctrl.toggleKingExchangeMode,
      icon: const Icon(Icons.swap_horiz, size: 18),
      label: const Text(StringsTr.kingExchangeButton),
    );
  }
}

class _CapturedStrip extends StatelessWidget {
  const _CapturedStrip({required this.pieces});

  final List<int> pieces;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: pieces.isEmpty
          ? const SizedBox.shrink()
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: pieces.length,
              separatorBuilder: (_, _) => const SizedBox(width: 2),
              itemBuilder: (context, idx) => Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.lightSquare.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Center(
                  child: TamerlanePieceWidget(piece: pieces[idx], size: 20),
                ),
              ),
            ),
    );
  }
}

class _MoveListBox extends StatelessWidget {
  const _MoveListBox({
    required this.entries,
    required this.controller,
    required this.horizontal,
  });

  final List<MoveLogEntry> entries;
  final ScrollController controller;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          StringsTr.noMovesYet,
          style: AppTheme.bodyStyle(size: 12, color: AppColors.textSecondary),
        ),
      );
    }

    // Group into full-move pairs (1. white black).
    final pairCount = (entries.length + 1) ~/ 2;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: horizontal
          ? ListView.separated(
              controller: controller,
              scrollDirection: Axis.horizontal,
              itemCount: pairCount,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final w = entries[idx * 2];
                final b = idx * 2 + 1 < entries.length
                    ? entries[idx * 2 + 1]
                    : null;
                return Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      b == null
                          ? '${idx + 1}. ${w.notationTr}'
                          : '${idx + 1}. ${w.notationTr}  ${b.notationTr}',
                      style: AppTheme.bodyStyle(size: 13, tabular: true),
                    ),
                  ),
                );
              },
            )
          : ListView.builder(
              controller: controller,
              itemCount: pairCount,
              itemBuilder: (context, idx) {
                final w = entries[idx * 2];
                final b = idx * 2 + 1 < entries.length
                    ? entries[idx * 2 + 1]
                    : null;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 30,
                        child: Text(
                          '${idx + 1}.',
                          style: AppTheme.bodyStyle(
                            size: 13,
                            color: AppColors.textSecondary,
                            tabular: true,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          w.notationTr,
                          style: AppTheme.bodyStyle(size: 13, tabular: true),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          b?.notationTr ?? '',
                          style: AppTheme.bodyStyle(size: 13, tabular: true),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.state});

  final GameUiState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(gameControllerProvider.notifier);
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            onPressed: state.canUndo ? () => unawaited(ctrl.undo()) : null,
            icon: const Icon(Icons.undo, size: 18),
            label: const Text(
              StringsTr.undoButton,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: ctrl.toggleFlip,
            icon: const Icon(Icons.screen_rotation_alt, size: 18),
            label: const Text(
              StringsTr.flipButton,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}

class _DismissedResultStrip extends StatelessWidget {
  const _DismissedResultStrip({
    required this.outcome,
    required this.onShowDetails,
  });

  final GameOutcome outcome;
  final VoidCallback onShowDetails;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onShowDetails,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: AppColors.accent),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                '${StringsTr.outcomeTitle(outcome)} — ${StringsTr.outcomeReason(outcome.reason)}',
                style: AppTheme.bodyStyle(
                  size: 13,
                  weight: 600,
                  color: AppColors.accent,
                ),
              ),
            ),
            const Icon(Icons.open_in_full, size: 16, color: AppColors.accent),
          ],
        ),
      ),
    );
  }
}

class _GameOverModal extends StatelessWidget {
  const _GameOverModal({
    required this.outcome,
    required this.onViewBoard,
    required this.onNewGame,
    required this.onMainMenu,
  });

  final GameOutcome outcome;
  final VoidCallback onViewBoard;
  final VoidCallback onNewGame;
  final VoidCallback onMainMenu;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background.withValues(alpha: 0.78),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.accent, width: 1.5),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  StringsTr.outcomeTitle(outcome),
                  textAlign: TextAlign.center,
                  style: AppTheme.headingStyle(
                    size: 26,
                    weight: 700,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  StringsTr.outcomeReason(outcome.reason),
                  textAlign: TextAlign.center,
                  style: AppTheme.bodyStyle(size: 14, height: 1.45),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: onNewGame,
                  child: const Text(StringsTr.newGameAction),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: onViewBoard,
                  child: const Text(StringsTr.viewBoard),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: onMainMenu,
                  child: const Text(StringsTr.mainMenu),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
