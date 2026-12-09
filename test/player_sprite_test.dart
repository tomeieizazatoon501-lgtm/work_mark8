import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/player_sprite.dart';

void main() {
  test('maps movement sectors to the requested eight directions', () {
    const cases = <(Offset, PlayerDirection8)>[
      (Offset(1, 0), PlayerDirection8.right),
      (Offset(1, 1), PlayerDirection8.downRight),
      (Offset(0, 1), PlayerDirection8.down),
      (Offset(-1, 1), PlayerDirection8.downLeft),
      (Offset(-1, 0), PlayerDirection8.left),
      (Offset(-1, -1), PlayerDirection8.upLeft),
      (Offset(0, -1), PlayerDirection8.up),
      (Offset(1, -1), PlayerDirection8.upRight),
    ];

    for (final (movement, expectedDirection) in cases) {
      final sample = resolvePlayerMovement(movement, PlayerDirection8.down);
      expect(sample.isMoving, isTrue);
      expect(sample.direction, expectedDirection);
    }
  });

  test('deadzone stops movement without changing the last direction', () {
    final sample = resolvePlayerMovement(
      const Offset(0.149, 0),
      PlayerDirection8.downLeft,
    );
    final atDeadzone = resolvePlayerMovement(
      const Offset(0.15, 0),
      PlayerDirection8.downLeft,
    );

    expect(sample.isMoving, isFalse);
    expect(sample.direction, PlayerDirection8.downLeft);
    expect(atDeadzone.isMoving, isTrue);
    expect(atDeadzone.direction, PlayerDirection8.right);
  });

  test('uses the exact idle and run rows for all directions', () {
    const expectedRows = {
      PlayerDirection8.down: (0, 8),
      PlayerDirection8.downRight: (1, 9),
      PlayerDirection8.right: (2, 10),
      PlayerDirection8.upRight: (3, 11),
      PlayerDirection8.up: (4, 12),
      PlayerDirection8.upLeft: (5, 13),
      PlayerDirection8.left: (6, 14),
      PlayerDirection8.downLeft: (7, 15),
    };

    for (final entry in expectedRows.entries) {
      final rows = playerSpriteRows[entry.key]!;
      expect((rows.idleRow, rows.runRow), entry.value);
    }
  });

  test('idle and run frame selection stays within available columns', () {
    const idle = PlayerSpriteSheet(
      direction: PlayerDirection8.down,
      motion: PlayerMotionState.idle,
      elapsed: 3,
    );
    const run = PlayerSpriteSheet(
      direction: PlayerDirection8.down,
      motion: PlayerMotionState.run,
      elapsed: 100,
    );

    expect(idle.frameColumn, inInclusiveRange(0, 3));
    expect(run.frameColumn, inInclusiveRange(0, 5));
  });
}
