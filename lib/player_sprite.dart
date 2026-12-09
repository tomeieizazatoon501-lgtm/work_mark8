import 'dart:math' as math;

import 'package:flutter/widgets.dart';

enum PlayerDirection8 {
  up,
  upRight,
  right,
  downRight,
  down,
  downLeft,
  left,
  upLeft,
}

enum PlayerMotionState { idle, run }

class PlayerMovementSample {
  const PlayerMovementSample({required this.direction, required this.isMoving});

  final PlayerDirection8 direction;
  final bool isMoving;
}

PlayerMovementSample resolvePlayerMovement(
  Offset movement,
  PlayerDirection8 lastDirection, {
  double deadzone = 0.15,
}) {
  final magnitude = math.sqrt(
    movement.dx * movement.dx + movement.dy * movement.dy,
  );
  if (magnitude < deadzone) {
    return PlayerMovementSample(direction: lastDirection, isMoving: false);
  }

  final degrees =
      (math.atan2(movement.dy, movement.dx) * 180 / math.pi + 360) % 360;
  final sector = ((degrees + 22.5) % 360) ~/ 45;
  const directionBySector = [
    PlayerDirection8.right,
    PlayerDirection8.downRight,
    PlayerDirection8.down,
    PlayerDirection8.downLeft,
    PlayerDirection8.left,
    PlayerDirection8.upLeft,
    PlayerDirection8.up,
    PlayerDirection8.upRight,
  ];

  return PlayerMovementSample(
    direction: directionBySector[sector],
    isMoving: true,
  );
}

class PlayerSpriteRows {
  const PlayerSpriteRows({
    required this.idleRow,
    required this.runRow,
    this.idleColumn = 0,
    this.framesPerSecond = 9,
  });

  final int idleRow;
  final int runRow;
  final int idleColumn;
  final double framesPerSecond;
}

const Map<PlayerDirection8, PlayerSpriteRows> playerSpriteRows = {
  // The sheet's horizontal and diagonal artwork is ordered opposite the
  // movement sectors; select its matching row instead of mirroring pixels.
  PlayerDirection8.down: PlayerSpriteRows(idleRow: 0, runRow: 8),
  PlayerDirection8.downRight: PlayerSpriteRows(idleRow: 1, runRow: 9),
  PlayerDirection8.right: PlayerSpriteRows(idleRow: 2, runRow: 10),
  PlayerDirection8.upRight: PlayerSpriteRows(idleRow: 3, runRow: 11),
  PlayerDirection8.up: PlayerSpriteRows(idleRow: 4, runRow: 12),
  PlayerDirection8.upLeft: PlayerSpriteRows(idleRow: 5, runRow: 13),
  PlayerDirection8.left: PlayerSpriteRows(idleRow: 6, runRow: 14),
  PlayerDirection8.downLeft: PlayerSpriteRows(idleRow: 7, runRow: 15),
};

class PlayerSpriteSheet extends StatelessWidget {
  const PlayerSpriteSheet({
    super.key,
    required this.direction,
    required this.motion,
    required this.elapsed,
    this.size = 40,
  });

  static const String assetPath = 'assets/images/player_topdown.png';
  static const int frameWidth = 32;
  static const int frameHeight = 32;
  // The available image is 192x512, so it has six columns and 16 rows.
  static const int columnCount = 6;
  static const int rowCount = 16;
  static const int idleFrameCount = 4;
  static const int runFrameCount = columnCount;

  final PlayerDirection8 direction;
  final PlayerMotionState motion;
  final double elapsed;
  final double size;

  int get frameColumn {
    final rows = playerSpriteRows[direction]!;
    if (motion == PlayerMotionState.idle) {
      return rows.idleColumn % idleFrameCount;
    }
    return (elapsed * rows.framesPerSecond).floor() % runFrameCount;
  }

  int get frameRow {
    final rows = playerSpriteRows[direction]!;
    return motion == PlayerMotionState.idle ? rows.idleRow : rows.runRow;
  }

  @override
  Widget build(BuildContext context) {
    final column = frameColumn;
    final row = frameRow;
    final scale = size / frameWidth;

    return SizedBox(
      key: const Key('day1-player-sprite'),
      width: size,
      height: size,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment(
            -1 + column * 2 / (columnCount - 1),
            -1 + row * 2 / (rowCount - 1),
          ),
          minWidth: frameWidth * columnCount * scale,
          maxWidth: frameWidth * columnCount * scale,
          minHeight: frameHeight * rowCount * scale,
          maxHeight: frameHeight * rowCount * scale,
          child: Image.asset(
            assetPath,
            width: frameWidth * columnCount * scale,
            height: frameHeight * rowCount * scale,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
            gaplessPlayback: true,
          ),
        ),
      ),
    );
  }
}
