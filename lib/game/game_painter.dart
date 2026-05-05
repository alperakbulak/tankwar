import 'package:flutter/material.dart';

import 'constants.dart';
import 'entities.dart';
import 'game_state.dart';

class GamePainter extends CustomPainter {
  final GameState game;
  GamePainter(this.game);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = kBgColor);

    final scale = size.shortestSide / kFieldSize;
    final dx = (size.width - kFieldSize * scale) / 2;
    final dy = (size.height - kFieldSize * scale) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    _drawField(canvas);
    _drawTiles(canvas);
    _drawEagleSprite(canvas);
    if (game.player.playerVisible) {
      _drawTank(canvas, game.player);
    }
    for (final e in game.enemies) {
      if (e.spawnInvulnFrames > 0 && (e.spawnInvulnFrames ~/ 4) % 2 == 0) continue;
      _drawTank(canvas, e);
    }
    for (final b in game.bullets) {
      canvas.drawRect(b.rect, Paint()..color = kBulletColor);
    }

    canvas.restore();

    if (game.status != GameStatus.playing) {
      _drawOverlay(canvas, size);
    }
  }

  void _drawField(Canvas c) {
    c.drawRect(
      const Rect.fromLTWH(0, 0, kFieldSize, kFieldSize),
      Paint()..color = const Color(0xFF202020),
    );
  }

  void _drawTiles(Canvas c) {
    for (int y = 0; y < kFieldTiles; y++) {
      for (int x = 0; x < kFieldTiles; x++) {
        final t = game.level.tiles[y][x];
        final r = Rect.fromLTWH(
          x * kTileSize,
          y * kTileSize,
          kTileSize,
          kTileSize,
        );
        switch (t) {
          case TileType.empty:
          case TileType.eagle:
            // Eagle handled by _drawEagleSprite.
            break;
          case TileType.brick:
            _drawBrick(c, r);
            break;
          case TileType.steel:
            _drawSteel(c, r);
            break;
          case TileType.water:
            c.drawRect(r, Paint()..color = const Color(0xFF1F4FE0));
            break;
          case TileType.bush:
            c.drawRect(r, Paint()..color = const Color(0xFF1FA01F));
            break;
        }
      }
    }
  }

  void _drawBrick(Canvas c, Rect r) {
    c.drawRect(r, Paint()..color = kBrickColor);
    final mortar = Paint()..color = kBrickMortar;
    c.drawRect(Rect.fromLTWH(r.left, r.top + 4, 16, 1), mortar);
    c.drawRect(Rect.fromLTWH(r.left, r.top + 12, 16, 1), mortar);
    c.drawRect(Rect.fromLTWH(r.left + 8, r.top, 1, 4), mortar);
    c.drawRect(Rect.fromLTWH(r.left + 4, r.top + 5, 1, 7), mortar);
    c.drawRect(Rect.fromLTWH(r.left + 12, r.top + 5, 1, 7), mortar);
    c.drawRect(Rect.fromLTWH(r.left + 8, r.top + 13, 1, 3), mortar);
  }

  void _drawSteel(Canvas c, Rect r) {
    c.drawRect(r, Paint()..color = kSteelColor);
    final hi = Paint()..color = kSteelHi;
    final lo = Paint()..color = kSteelLo;
    c.drawRect(Rect.fromLTWH(r.left, r.top, 16, 1), hi);
    c.drawRect(Rect.fromLTWH(r.left, r.top, 1, 8), hi);
    c.drawRect(Rect.fromLTWH(r.left + 8, r.top + 8, 8, 1), hi);
    c.drawRect(Rect.fromLTWH(r.left + 8, r.top + 8, 1, 8), hi);
    c.drawRect(Rect.fromLTWH(r.left, r.top + 8, 16, 1), lo);
    c.drawRect(Rect.fromLTWH(r.left + 8, r.top, 1, 16), lo);
    c.drawRect(Rect.fromLTWH(r.left + 15, r.top, 1, 16), lo);
    c.drawRect(Rect.fromLTWH(r.left, r.top + 15, 16, 1), lo);
  }

  void _drawEagleSprite(Canvas c) {
    bool any = false;
    for (int y = 24; y < 26; y++) {
      for (int x = 12; x < 14; x++) {
        if (game.level.tiles[y][x] == TileType.eagle) any = true;
      }
    }
    final p = game.level.eaglePos;
    final box = Rect.fromLTWH(p.dx, p.dy, kTankSize, kTankSize);
    c.drawRect(box, Paint()..color = kEagleBg);
    if (any) {
      final fg = Paint()..color = kEagleFg;
      final acc = Paint()..color = kEagleAccent;
      // Wings
      c.drawRect(Rect.fromLTWH(p.dx + 8, p.dy + 6, 16, 4), fg);
      c.drawRect(Rect.fromLTWH(p.dx + 4, p.dy + 10, 24, 4), fg);
      // Body
      c.drawRect(Rect.fromLTWH(p.dx + 12, p.dy + 14, 8, 12), fg);
      // Head/eye
      c.drawRect(Rect.fromLTWH(p.dx + 13, p.dy + 8, 2, 2), Paint()..color = Colors.black);
      c.drawRect(Rect.fromLTWH(p.dx + 17, p.dy + 8, 2, 2), Paint()..color = Colors.black);
      // Beak
      c.drawRect(Rect.fromLTWH(p.dx + 14, p.dy + 26, 4, 3), acc);
    } else {
      final blood = Paint()..color = const Color(0xFFC81F1F);
      c.drawRect(Rect.fromLTWH(p.dx + 4, p.dy + 12, 24, 8), blood);
      c.drawRect(Rect.fromLTWH(p.dx + 8, p.dy + 8, 16, 16), blood);
    }
  }

  void _drawTank(Canvas c, Tank t) {
    final color = t.isPlayer ? kPlayerColor : kEnemyColor;
    final trim = t.isPlayer ? kPlayerTrim : kEnemyTrim;
    c.save();
    c.translate(t.pos.dx + kTankSize / 2, t.pos.dy + kTankSize / 2);
    c.rotate(t.direction.angle);
    final body = Paint()..color = color;
    final dark = Paint()..color = trim;

    // Treads (left/right) — animate by alternating block pattern.
    c.drawRect(const Rect.fromLTWH(-16, -14, 6, 28), body);
    c.drawRect(const Rect.fromLTWH(10, -14, 6, 28), body);
    final treadOffset = (t.treadAnim ~/ 4) % 2 == 0 ? 0 : 2;
    for (int y = -14 + treadOffset; y < 14; y += 4) {
      c.drawRect(Rect.fromLTWH(-16, y.toDouble(), 6, 2), dark);
      c.drawRect(Rect.fromLTWH(10, y.toDouble(), 6, 2), dark);
    }
    // Hull
    c.drawRect(const Rect.fromLTWH(-9, -8, 18, 16), body);
    c.drawRect(const Rect.fromLTWH(-7, -6, 14, 12), dark);
    c.drawRect(const Rect.fromLTWH(-5, -4, 10, 8), body);
    // Cannon
    c.drawRect(const Rect.fromLTWH(-1.5, -16, 3, 12), body);
    c.drawRect(const Rect.fromLTWH(-1.5, -16, 3, 1), dark);
    c.restore();
  }

  void _drawOverlay(Canvas c, Size size) {
    final paint = Paint()..color = const Color(0xCC000000);
    c.drawRect(Offset.zero & size, paint);

    final win = game.status == GameStatus.won;
    final title = win ? 'KAZANDIN!' : 'OYUN BITTI';
    final color = win ? const Color(0xFFFFD83A) : const Color(0xFFE04040);
    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    tp.text = TextSpan(
      text: title,
      style: TextStyle(
        color: color,
        fontFamily: 'monospace',
        fontSize: 36,
        fontWeight: FontWeight.bold,
        letterSpacing: 4,
      ),
    );
    tp.layout();
    tp.paint(
      c,
      Offset((size.width - tp.width) / 2, size.height / 2 - tp.height - 6),
    );

    final tp2 = TextPainter(textDirection: TextDirection.ltr);
    tp2.text = TextSpan(
      text: 'SKOR ${game.score}\nYENIDEN BASLAT: R',
      style: const TextStyle(
        color: Colors.white,
        fontFamily: 'monospace',
        fontSize: 16,
        height: 1.4,
      ),
    );
    tp2.textAlign = TextAlign.center;
    tp2.layout(maxWidth: size.width);
    tp2.paint(
      c,
      Offset((size.width - tp2.width) / 2, size.height / 2 + 8),
    );
  }

  @override
  bool shouldRepaint(covariant GamePainter old) => true;
}

extension on Tank {
  bool get playerVisible {
    if (!isPlayer) return true;
    if (spawnInvulnFrames <= 0) return true;
    return (spawnInvulnFrames ~/ 4) % 2 == 1;
  }
}
