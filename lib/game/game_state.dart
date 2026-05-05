import 'dart:math';

import 'package:flutter/services.dart';

import 'constants.dart';
import 'entities.dart';

class GameState {
  late Level level;
  late Tank player;
  final List<Tank> enemies = [];
  final List<Bullet> bullets = [];
  int playerLives;
  int enemiesLeftToSpawn;
  int score;
  int spawnCooldown;
  int _spawnSlot;
  GameStatus status;
  final Set<LogicalKeyboardKey> heldKeys = {};
  final Random _rng;

  GameState({Random? rng})
    : _rng = rng ?? Random(),
      playerLives = kPlayerLives,
      enemiesLeftToSpawn = kEnemyTotal,
      score = 0,
      spawnCooldown = 0,
      _spawnSlot = 0,
      status = GameStatus.playing {
    _resetLevel();
  }

  void _resetLevel() {
    level = Level.stage1();
    player = Tank(
      pos: level.playerSpawn,
      direction: Direction.up,
      speed: kPlayerSpeed,
      isPlayer: true,
    );
  }

  void restart() {
    enemies.clear();
    bullets.clear();
    playerLives = kPlayerLives;
    enemiesLeftToSpawn = kEnemyTotal;
    score = 0;
    spawnCooldown = 0;
    _spawnSlot = 0;
    status = GameStatus.playing;
    _resetLevel();
  }

  void update() {
    if (status != GameStatus.playing) return;
    _updatePlayerInput();
    _spawnEnemies();
    _updateEnemyAI();
    _updateBullets();
    _checkWinLoss();
  }

  void shoot() {
    if (status != GameStatus.playing) return;
    if (player.shootCooldown > 0) return;
    player.shootCooldown = kPlayerShootCooldown;
    bullets.add(
      Bullet(
        pos: player.nozzlePos,
        direction: player.direction,
        speed: kBulletSpeed,
        fromPlayer: true,
      ),
    );
  }

  void _updatePlayerInput() {
    if (player.shootCooldown > 0) player.shootCooldown--;
    if (player.spawnInvulnFrames > 0) player.spawnInvulnFrames--;

    Direction? dir;
    if (heldKeys.contains(LogicalKeyboardKey.arrowUp) ||
        heldKeys.contains(LogicalKeyboardKey.keyW)) {
      dir = Direction.up;
    } else if (heldKeys.contains(LogicalKeyboardKey.arrowRight) ||
        heldKeys.contains(LogicalKeyboardKey.keyD)) {
      dir = Direction.right;
    } else if (heldKeys.contains(LogicalKeyboardKey.arrowDown) ||
        heldKeys.contains(LogicalKeyboardKey.keyS)) {
      dir = Direction.down;
    } else if (heldKeys.contains(LogicalKeyboardKey.arrowLeft) ||
        heldKeys.contains(LogicalKeyboardKey.keyA)) {
      dir = Direction.left;
    }
    if (dir != null) {
      _moveTank(player, dir);
      player.treadAnim = (player.treadAnim + 1) % 8;
    }
  }

  void _moveTank(Tank tank, Direction dir) {
    if (tank.direction != dir) {
      tank.direction = dir;
      // Snap perpendicular axis to a half-tile grid for smoother turning.
      if (dir == Direction.up || dir == Direction.down) {
        tank.pos = Offset(
          (tank.pos.dx / kTileSize).round() * kTileSize,
          tank.pos.dy,
        );
      } else {
        tank.pos = Offset(
          tank.pos.dx,
          (tank.pos.dy / kTileSize).round() * kTileSize,
        );
      }
    }
    final v = dir.vector;
    final next = tank.pos + Offset(v.dx * tank.speed, v.dy * tank.speed);
    if (_canTankBeAt(tank, next)) {
      tank.pos = next;
    }
  }

  bool _canTankBeAt(Tank tank, Offset pos) {
    final r = Rect.fromLTWH(pos.dx, pos.dy, kTankSize, kTankSize);
    if (r.left < 0 || r.top < 0 || r.right > kFieldSize || r.bottom > kFieldSize) {
      return false;
    }
    final x0 = (r.left / kTileSize).floor();
    final x1 = ((r.right - 0.001) / kTileSize).floor();
    final y0 = (r.top / kTileSize).floor();
    final y1 = ((r.bottom - 0.001) / kTileSize).floor();
    for (int y = y0; y <= y1; y++) {
      for (int x = x0; x <= x1; x++) {
        if (x < 0 || y < 0 || x >= kFieldTiles || y >= kFieldTiles) continue;
        if (_isTileSolidForTank(level.tiles[y][x])) return false;
      }
    }
    final all = <Tank>[player, ...enemies];
    for (final other in all) {
      if (identical(other, tank)) continue;
      if (r.overlaps(other.rect.deflate(0.5))) return false;
    }
    return true;
  }

  bool _isTileSolidForTank(TileType t) {
    return t == TileType.brick ||
        t == TileType.steel ||
        t == TileType.water ||
        t == TileType.eagle;
  }

  void _spawnEnemies() {
    if (enemies.length >= kEnemyMaxOnField) return;
    if (enemiesLeftToSpawn <= 0) return;
    if (spawnCooldown > 0) {
      spawnCooldown--;
      return;
    }
    // Round-robin through the spawn slots so enemies appear left/center/right.
    for (int attempt = 0; attempt < level.enemySpawns.length; attempt++) {
      final slot = (_spawnSlot + attempt) % level.enemySpawns.length;
      final spawn = level.enemySpawns[slot];
      final r = Rect.fromLTWH(spawn.dx, spawn.dy, kTankSize, kTankSize);
      bool free = true;
      for (final t in <Tank>[player, ...enemies]) {
        if (r.overlaps(t.rect)) {
          free = false;
          break;
        }
      }
      if (free) {
        enemies.add(
          Tank(
            pos: spawn,
            direction: Direction.down,
            speed: kEnemySpeed,
            isPlayer: false,
            aiThinkTimer: 30 + _rng.nextInt(60),
          ),
        );
        enemiesLeftToSpawn--;
        _spawnSlot = (slot + 1) % level.enemySpawns.length;
        spawnCooldown = kSpawnCooldownFrames;
        return;
      }
    }
  }

  void _updateEnemyAI() {
    for (final e in enemies) {
      if (e.spawnInvulnFrames > 0) e.spawnInvulnFrames--;
      if (e.shootCooldown > 0) e.shootCooldown--;
      e.aiThinkTimer--;

      final blocked = !_canStepInDir(e, e.direction);
      if (e.aiThinkTimer <= 0 || blocked) {
        e.direction = _pickEnemyDir(e);
        e.aiThinkTimer = 40 + _rng.nextInt(80);
      }
      if (_canStepInDir(e, e.direction)) {
        _moveTank(e, e.direction);
        e.treadAnim = (e.treadAnim + 1) % 8;
      }
      if (e.shootCooldown == 0 && _rng.nextInt(100) < 3) {
        e.shootCooldown = kEnemyShootCooldown;
        bullets.add(
          Bullet(
            pos: e.nozzlePos,
            direction: e.direction,
            speed: kBulletSpeed * 0.7,
            fromPlayer: false,
          ),
        );
      }
    }
  }

  bool _canStepInDir(Tank tank, Direction dir) {
    final v = dir.vector;
    final next = tank.pos + Offset(v.dx * tank.speed, v.dy * tank.speed);
    return _canTankBeAt(tank, next);
  }

  Direction _pickEnemyDir(Tank e) {
    final target = _rng.nextBool() ? level.eaglePos : player.pos;
    final dx = target.dx - e.pos.dx;
    final dy = target.dy - e.pos.dy;
    final preferred = <Direction>[];
    if (dx.abs() > dy.abs()) {
      preferred.add(dx > 0 ? Direction.right : Direction.left);
      preferred.add(dy > 0 ? Direction.down : Direction.up);
    } else {
      preferred.add(dy > 0 ? Direction.down : Direction.up);
      preferred.add(dx > 0 ? Direction.right : Direction.left);
    }
    final fallback = [...Direction.values]..shuffle(_rng);
    final candidates = <Direction>[...preferred, ...fallback];
    for (final d in candidates) {
      // Look a few pixels ahead so the enemy doesn't flip-flop on the spot.
      final v = d.vector;
      final probe = e.pos + Offset(v.dx * e.speed * 4, v.dy * e.speed * 4);
      if (_canTankBeAt(e, probe)) return d;
    }
    return Direction.values[_rng.nextInt(4)];
  }

  void _updateBullets() {
    for (final b in bullets) {
      if (b.dead) continue;
      final v = b.direction.vector;
      b.pos = b.pos + Offset(v.dx * b.speed, v.dy * b.speed);
      if (b.pos.dx < 0 ||
          b.pos.dy < 0 ||
          b.pos.dx > kFieldSize ||
          b.pos.dy > kFieldSize) {
        b.dead = true;
        continue;
      }
      _bulletTileCollision(b);
      if (b.dead) continue;
      _bulletTankCollision(b);
    }
    // Bullet vs bullet (cancel each other).
    for (int i = 0; i < bullets.length; i++) {
      if (bullets[i].dead) continue;
      for (int j = i + 1; j < bullets.length; j++) {
        if (bullets[j].dead) continue;
        if (bullets[i].rect.overlaps(bullets[j].rect)) {
          bullets[i].dead = true;
          bullets[j].dead = true;
          break;
        }
      }
    }
    bullets.removeWhere((b) => b.dead);
  }

  void _bulletTileCollision(Bullet b) {
    final r = b.rect;
    final x0 = (r.left / kTileSize).floor();
    final x1 = ((r.right - 0.001) / kTileSize).floor();
    final y0 = (r.top / kTileSize).floor();
    final y1 = ((r.bottom - 0.001) / kTileSize).floor();
    bool hit = false;
    bool destroyedBrick = false;
    for (int y = y0; y <= y1; y++) {
      for (int x = x0; x <= x1; x++) {
        if (x < 0 || y < 0 || x >= kFieldTiles || y >= kFieldTiles) continue;
        final t = level.tiles[y][x];
        if (t == TileType.brick) {
          level.tiles[y][x] = TileType.empty;
          hit = true;
          destroyedBrick = true;
        } else if (t == TileType.steel) {
          hit = true;
        } else if (t == TileType.eagle) {
          level.tiles[y][x] = TileType.empty;
          hit = true;
          status = GameStatus.lost;
        }
      }
    }
    if (hit) {
      b.dead = true;
      if (destroyedBrick && b.fromPlayer) score += 5;
    }
  }

  void _bulletTankCollision(Bullet b) {
    if (b.fromPlayer) {
      for (int i = 0; i < enemies.length; i++) {
        final e = enemies[i];
        if (e.spawnInvulnFrames > 0) continue;
        if (b.rect.overlaps(e.rect)) {
          enemies.removeAt(i);
          b.dead = true;
          score += 100;
          return;
        }
      }
    } else {
      if (player.spawnInvulnFrames > 0) return;
      if (b.rect.overlaps(player.rect)) {
        b.dead = true;
        playerLives--;
        if (playerLives <= 0) {
          status = GameStatus.lost;
        } else {
          player.pos = level.playerSpawn;
          player.direction = Direction.up;
          player.spawnInvulnFrames = kSpawnInvulnFrames;
        }
      }
    }
  }

  void _checkWinLoss() {
    if (enemiesLeftToSpawn == 0 && enemies.isEmpty) {
      status = GameStatus.won;
    }
  }
}
