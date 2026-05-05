import 'package:flutter/foundation.dart';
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
  bool _fireHeld = false;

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
      if (_fireHeld) game.shoot();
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

  void _virtualDirDown(LogicalKeyboardKey key) {
    game.heldKeys.add(key);
  }

  void _virtualDirUp(LogicalKeyboardKey key) {
    game.heldKeys.remove(key);
  }

  void _virtualFireDown() {
    if (game.status == GameStatus.playing) {
      _fireHeld = true;
      game.shoot();
    } else {
      game.restart();
    }
  }

  void _virtualFireUp() {
    _fireHeld = false;
  }

  bool get _showTouchControls {
    final platform = defaultTargetPlatform;
    return platform == TargetPlatform.iOS || platform == TargetPlatform.android;
  }

  @override
  Widget build(BuildContext context) {
    final showTouch = _showTouchControls;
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
                if (showTouch)
                  _TouchControls(
                    onDirDown: _virtualDirDown,
                    onDirUp: _virtualDirUp,
                    onFireDown: _virtualFireDown,
                    onFireUp: _virtualFireUp,
                    onRestart: game.restart,
                  )
                else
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

class _TouchControls extends StatelessWidget {
  final void Function(LogicalKeyboardKey key) onDirDown;
  final void Function(LogicalKeyboardKey key) onDirUp;
  final VoidCallback onFireDown;
  final VoidCallback onFireUp;
  final VoidCallback onRestart;

  const _TouchControls({
    required this.onDirDown,
    required this.onDirUp,
    required this.onFireDown,
    required this.onFireUp,
    required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF101010),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _DPad(onDirDown: onDirDown, onDirUp: onDirUp),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _HoldButton(
                size: 92,
                color: const Color(0xFFB02020),
                label: 'ATES',
                onDown: onFireDown,
                onUp: onFireUp,
              ),
              const SizedBox(height: 10),
              _TapButton(
                size: 56,
                color: const Color(0xFF3A3A3A),
                label: 'R',
                onTap: onRestart,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DPad extends StatelessWidget {
  final void Function(LogicalKeyboardKey key) onDirDown;
  final void Function(LogicalKeyboardKey key) onDirUp;
  const _DPad({required this.onDirDown, required this.onDirUp});

  Widget _empty() => const SizedBox(width: 56, height: 56);

  Widget _dir(String label, LogicalKeyboardKey key) => _HoldButton(
    size: 56,
    color: const Color(0xFF3A3A3A),
    label: label,
    onDown: () => onDirDown(key),
    onUp: () => onDirUp(key),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [_empty(), _dir('^', LogicalKeyboardKey.arrowUp), _empty()],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dir('<', LogicalKeyboardKey.arrowLeft),
            _empty(),
            _dir('>', LogicalKeyboardKey.arrowRight),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [_empty(), _dir('v', LogicalKeyboardKey.arrowDown), _empty()],
        ),
      ],
    );
  }
}

class _HoldButton extends StatefulWidget {
  final double size;
  final Color color;
  final String label;
  final VoidCallback onDown;
  final VoidCallback onUp;

  const _HoldButton({
    required this.size,
    required this.color,
    required this.label,
    required this.onDown,
    required this.onUp,
  });

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  bool _pressed = false;

  void _down() {
    if (_pressed) return;
    _pressed = true;
    widget.onDown();
    setState(() {});
  }

  void _up() {
    if (!_pressed) return;
    _pressed = false;
    widget.onUp();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _down(),
      onPointerUp: (_) => _up(),
      onPointerCancel: (_) => _up(),
      child: Container(
        width: widget.size,
        height: widget.size,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _pressed ? widget.color.withValues(alpha: 0.6) : widget.color,
          border: Border.all(
            color: const Color(0xFFCCCCCC),
            width: _pressed ? 1 : 2,
          ),
        ),
        child: Center(
          child: Text(
            widget.label,
            style: TextStyle(
              color: Colors.white,
              fontSize: widget.size > 70 ? 22 : 26,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _TapButton extends StatelessWidget {
  final double size;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _TapButton({
    required this.size,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => onTap(),
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: const Color(0xFFCCCCCC), width: 2),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ),
    );
  }
}
