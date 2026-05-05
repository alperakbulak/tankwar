import 'package:flutter/painting.dart';

const double kTileSize = 16.0;
const int kFieldTiles = 26;
const double kFieldSize = kFieldTiles * kTileSize;
const double kTankSize = 32.0;
const double kBulletSize = 4.0;

const double kPlayerSpeed = 1.5;
const double kEnemySpeed = 1.0;
const double kBulletSpeed = 4.0;

const int kEnemyTotal = 20;
const int kEnemyMaxOnField = 4;
const int kPlayerLives = 3;
const int kSpawnCooldownFrames = 90;
const int kPlayerShootCooldown = 18;
const int kEnemyShootCooldown = 50;
const int kSpawnInvulnFrames = 90;

const Color kBgColor = Color(0xFF000000);
const Color kFieldFrame = Color(0xFF7F7F7F);
const Color kBrickColor = Color(0xFFAD4E1A);
const Color kBrickMortar = Color(0xFF000000);
const Color kSteelColor = Color(0xFFA1A1A1);
const Color kSteelHi = Color(0xFFE0E0E0);
const Color kSteelLo = Color(0xFF505050);
const Color kPlayerColor = Color(0xFFE7C600);
const Color kPlayerTrim = Color(0xFFA17F00);
const Color kEnemyColor = Color(0xFFE0E0E0);
const Color kEnemyTrim = Color(0xFF6F6F6F);
const Color kBulletColor = Color(0xFFFFFFFF);
const Color kEagleBg = Color(0xFF6F6F6F);
const Color kEagleFg = Color(0xFFFFFFFF);
const Color kEagleAccent = Color(0xFFFFC81F);
const Color kHudBg = Color(0xFF7F7F7F);
const Color kHudFg = Color(0xFF000000);
const Color kFlashColor = Color(0xFFFFFFFF);

enum Direction { up, right, down, left }

extension DirectionVec on Direction {
  Offset get vector {
    switch (this) {
      case Direction.up:
        return const Offset(0, -1);
      case Direction.right:
        return const Offset(1, 0);
      case Direction.down:
        return const Offset(0, 1);
      case Direction.left:
        return const Offset(-1, 0);
    }
  }

  double get angle {
    switch (this) {
      case Direction.up:
        return 0;
      case Direction.right:
        return 1.5707963267948966;
      case Direction.down:
        return 3.141592653589793;
      case Direction.left:
        return -1.5707963267948966;
    }
  }
}

enum TileType { empty, brick, steel, water, bush, eagle }

enum GameStatus { playing, won, lost }
