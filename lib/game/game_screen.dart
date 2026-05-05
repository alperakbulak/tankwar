import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'constants.dart';
import 'game_painter.dart';
import 'game_state.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final GameState game;
  late final Ticker ticker;
  late final FocusNode focusNode;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    game = GameState();
    focusNode = FocusNode();
    ticker = createTicker(_onTick);
    ticker.start();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => focusNode.requestFocus(),
    );
  }

  @override
  void dispose() {
    ticker.dispose();
    focusNode.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = elapsed - _last;
    _last = elapsed;
    final steps = (dt.inMicroseconds / 16667).round().clamp(1, 4);
    for (int i = 0; i < steps; i++) {
      game.update();
    }
    setState(() {});
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      game.heldKeys.add(event.logicalKey);
      if (event is KeyDownEvent) {
        if (event.logicalKey == LogicalKeyboardKey.space ||
            event.logicalKey == LogicalKeyboardKey.keyJ ||
            event.logicalKey == LogicalKeyboardKey.enter) {
          if (game.status == GameStatus.playing) {
            game.shoot();
          } else {
            game.restart();
          }
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.keyR) {
          game.restart();
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.handled;
    } else if (event is KeyUpEvent) {
      game.heldKeys.remove(event.logicalKey);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgColor,
      body: SafeArea(
        child: Focus(
          focusNode: focusNode,
          autofocus: true,
          onKeyEvent: _onKey,
          child: GestureDetector(
            onTap: () => focusNode.requestFocus(),
            child: Column(
              children: [
                _Hud(game: game),
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: CustomPaint(painter: GamePainter(game)),
                    ),
                  ),
                ),
                const _Help(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  final GameState game;
  const _Hud({required this.game});

  @override
  Widget build(BuildContext context) {
    final remaining = game.enemies.length + game.enemiesLeftToSpawn;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: kHudBg,
      child: DefaultTextStyle(
        style: const TextStyle(
          color: kHudFg,
          fontFamily: 'monospace',
          fontSize: 16,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('SKOR ${game.score.toString().padLeft(5, '0')}'),
            Text('CAN ${game.playerLives}'),
            Text('DUSMAN $remaining'),
          ],
        ),
      ),
    );
  }
}

class _Help extends StatelessWidget {
  const _Help();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFF181818),
      child: const Text(
        'OK / WASD: hareket    BOSLUK: ates    R: yeniden basla',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFFCCCCCC),
          fontFamily: 'monospace',
          fontSize: 12,
          letterSpacing: 1,
        ),
      ),
    );
  }
}
