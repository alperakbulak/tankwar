import 'package:flutter/painting.dart';

import 'constants.dart';

class Tank {
  Offset pos;
  Direction direction;
  final double speed;
  final bool isPlayer;
  int spawnInvulnFrames;
  int shootCooldown;
  int aiThinkTimer;
  int treadAnim;

  Tank({
    required this.pos,
    required this.direction,
    required this.speed,
    required this.isPlayer,
    this.spawnInvulnFrames = kSpawnInvulnFrames,
    this.shootCooldown = 0,
    this.aiThinkTimer = 0,
    this.treadAnim = 0,
  });

  Rect get rect => Rect.fromLTWH(pos.dx, pos.dy, kTankSize, kTankSize);

  Offset get nozzlePos {
    final cx = pos.dx + kTankSize / 2;
    final cy = pos.dy + kTankSize / 2;
    final v = direction.vector;
    return Offset(
      cx + v.dx * (kTankSize / 2) - kBulletSize / 2,
      cy + v.dy * (kTankSize / 2) - kBulletSize / 2,
    );
  }
}

class Bullet {
  Offset pos;
  final Direction direction;
  final double speed;
  final bool fromPlayer;
  bool dead;

  Bullet({
    required this.pos,
    required this.direction,
    required this.speed,
    required this.fromPlayer,
    this.dead = false,
  });

  Rect get rect => Rect.fromLTWH(pos.dx, pos.dy, kBulletSize, kBulletSize);
}

class Level {
  final List<List<TileType>> tiles;
  final Offset playerSpawn;
  final List<Offset> enemySpawns;
  final Offset eaglePos;

  Level._(this.tiles, this.playerSpawn, this.enemySpawns, this.eaglePos);

  factory Level.stage1() {
    final t = List.generate(
      kFieldTiles,
      (_) => List.filled(kFieldTiles, TileType.empty),
    );

    void rect(int x, int y, int w, int h, TileType type) {
      for (int j = y; j < y + h && j < kFieldTiles; j++) {
        for (int i = x; i < x + w && i < kFieldTiles; i++) {
          if (i < 0 || j < 0) continue;
          t[j][i] = type;
        }
      }
    }

    // Symmetric brick clusters across the field.
    rect(4, 4, 2, 6, TileType.brick);
    rect(20, 4, 2, 6, TileType.brick);
    rect(8, 4, 2, 4, TileType.brick);
    rect(16, 4, 2, 4, TileType.brick);
    rect(11, 4, 4, 2, TileType.brick);

    rect(2, 12, 4, 2, TileType.brick);
    rect(20, 12, 4, 2, TileType.brick);

    rect(8, 10, 2, 6, TileType.brick);
    rect(16, 10, 2, 6, TileType.brick);

    rect(4, 18, 2, 4, TileType.brick);
    rect(20, 18, 2, 4, TileType.brick);

    // Steel pillars.
    rect(11, 12, 4, 2, TileType.steel);
    rect(0, 8, 2, 2, TileType.steel);
    rect(24, 8, 2, 2, TileType.steel);

    // Eagle base at the bottom-center, walled in with bricks.
    rect(11, 23, 4, 1, TileType.brick);
    rect(11, 24, 1, 2, TileType.brick);
    rect(14, 24, 1, 2, TileType.brick);
    rect(12, 24, 2, 2, TileType.eagle);

    return Level._(
      t,
      const Offset(8 * kTileSize, 24 * kTileSize),
      const [
        Offset(0, 0),
        Offset(12 * kTileSize, 0),
        Offset(24 * kTileSize, 0),
      ],
      const Offset(12 * kTileSize, 24 * kTileSize),
    );
  }
}
