import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/flood_escape_stage.dart';
import 'package:flutter_application_1/news_intro.dart';
import 'package:flutter_application_1/runner_demo.dart';
import 'package:flutter_application_1/day1_screen.dart';
import 'package:flutter_application_1/player_sprite.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('new menu keeps the old minigame menu available', (tester) async {
    await tester.pumpWidget(const EscapeApp());
    await tester.pumpAndSettle();

    expect(find.text('7 Days\nSurvival'), findsOneWidget);
    expect(find.byKey(const Key('play-button')), findsOneWidget);
    expect(
      tester
          .widget<ExpansionTile>(find.byKey(const Key('legacy-menu-expansion')))
          .initiallyExpanded,
      isFalse,
    );
    await tester.tap(find.byKey(const Key('legacy-menu-expansion')));
    await tester.pumpAndSettle();
    final oldMenuButton = find.byKey(const Key('open-legacy-menu-button'));
    await tester.ensureVisible(oldMenuButton);
    await tester.tap(oldMenuButton);
    await tester.pumpAndSettle();

    _expectLegacyMenu(tester);
    await tester.tap(find.byKey(const Key('legacy-menu-back-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('play-button')), findsOneWidget);
  });

  testWidgets('news intro advances through all lines before day one', (
    tester,
  ) async {
    await tester.pumpWidget(const EscapeApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('play-button')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));

    const dialogue = [
      'ด่วนครับ! ศูนย์เตือนภัยตรวจพบความผิดปกติของชั้นบรรยากาศขั้นรุนแรงทั่วทั้งเมือง',
      'เราจะต้องเผชิญกับภัยพิบัติวิปริตต่อเนื่องถึง 7 วันเต็ม ทั้งแผ่นดินไหว พายุ น้ำท่วม และไฟไหม้',
      'ใช้เวลาช่วงกลางวันซ่อมแซมบ้านและเตรียมอุปกรณ์ให้พร้อม ก่อนที่ภัยจะถล่มในทุกๆ คืน!',
      'เดี๋ยวก่อน... สัญญาณพลังงานประหลาดนี้ถูกส่งมาจากศูนย์วิจัยทางทิศเหนือ พวกเขากำลังทำอะไร—',
    ];
    expect(find.text(dialogue.first), findsOneWidget);
    expect(find.byKey(const Key('start-day-one-button')), findsNothing);

    for (var index = 1; index < dialogue.length; index++) {
      await tester.tap(find.byKey(const Key('news-dialogue-tap-area')));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text(dialogue[index]), findsOneWidget);
    }

    expect(find.byKey(const Key('start-day-one-button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('start-day-one-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(Day1Screen), findsOneWidget);
    expect(find.text('ประกาศเตือนภัยวันที่ 1'), findsOneWidget);
  });

  testWidgets('day one top-down map supports portrait and landscape', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(390, 844), const Size(844, 390)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(home: Day1Screen(key: ValueKey(size))),
      );
      await tester.pump();

      expect(find.byKey(const Key('day1-acknowledge-button')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('day1-acknowledge-button')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('day1-virtual-joystick')), findsOneWidget);
      final scene = tester.getRect(find.byKey(const Key('day1-topdown-scene')));
      final player = tester.getRect(find.byKey(const Key('day1-player')));
      expect(player.center.dx, closeTo(scene.center.dx, 1));
      expect(player.center.dy, closeTo(scene.center.dy, 1));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('day one camera transitions through the house doorway', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: Day1Screen()));
    await tester.pump();
    await tester.tap(find.byKey(const Key('day1-acknowledge-button')));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('day1-camera-inside-house')), findsOneWidget);

    final joystick = find.byKey(const Key('day1-virtual-joystick'));
    final exitGesture = await tester.startGesture(tester.getCenter(joystick));
    await exitGesture.moveBy(const Offset(0, 70));
    await tester.pump(const Duration(seconds: 2));
    await exitGesture.up();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.byKey(const Key('day1-camera-outside-house')), findsOneWidget);

    final enterGesture = await tester.startGesture(tester.getCenter(joystick));
    await enterGesture.moveBy(const Offset(0, -70));
    await tester.pump(const Duration(seconds: 2));
    await enterGesture.up();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.byKey(const Key('day1-camera-inside-house')), findsOneWidget);
    expect(
      find.byKey(const Key('day1-outside-house-darkness')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('day one room renders furniture models and interactions', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Day1Screen()));
    await tester.pump();
    await tester.tap(find.byKey(const Key('day1-acknowledge-button')));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('day1-furniture-models')), findsOneWidget);
    expect(find.byKey(const Key('day1-furniture-bed')), findsOneWidget);
    expect(find.byKey(const Key('day1-furniture-wardrobe')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('day one table interaction requires a two-second hold', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Day1Screen()));
    await tester.pump();
    await tester.tap(find.byKey(const Key('day1-acknowledge-button')));
    await tester.pump(const Duration(milliseconds: 50));

    final table = find.byKey(const Key('day1-object-table'));
    final hold = await tester.startGesture(tester.getCenter(table));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('day1-interaction-progress')), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1600));
    expect(
      find.text('ต้องใช้ไม้ 2 ชิ้นและหิน 1 ก้อนเพื่อเสริมโต๊ะ'),
      findsOneWidget,
    );
    await hold.up();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('day one joystick moves horizontally toward resources', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const MaterialApp(home: Day1Screen()));
    await tester.pump();
    await tester.tap(find.byKey(const Key('day1-acknowledge-button')));
    await tester.pump(const Duration(milliseconds: 50));
    final spriteFinder = find.byType(PlayerSpriteSheet);
    expect(
      tester.widget<PlayerSpriteSheet>(spriteFinder).motion,
      PlayerMotionState.idle,
    );

    final rock = find.byKey(const Key('day1-object-rock-3'));
    final initialRockCenter = tester.getCenter(rock);
    final joystick = find.byKey(const Key('day1-virtual-joystick'));
    final gesture = await tester.startGesture(tester.getCenter(joystick));
    await gesture.moveBy(const Offset(35, 0));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.getCenter(rock).dx, lessThan(initialRockCenter.dx));
    final runningSprite = tester.widget<PlayerSpriteSheet>(spriteFinder);
    expect(runningSprite.motion, PlayerMotionState.run);
    expect(runningSprite.direction, PlayerDirection8.right);

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 50));
    final idleSprite = tester.widget<PlayerSpriteSheet>(spriteFinder);
    expect(idleSprite.motion, PlayerMotionState.idle);
    expect(idleSprite.direction, PlayerDirection8.right);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nearby rocks show a pickaxe and animate while held', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const MaterialApp(home: Day1Screen()));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(find.byKey(const Key('day1-rock-sprite-rock-1')), findsOneWidget);
    for (final treeId in ['tree-1', 'tree-2', 'tree-3', 'tree-4']) {
      expect(find.byKey(Key('day1-tree-sprite-$treeId')), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('day1-acknowledge-button')));
    await tester.pump(const Duration(milliseconds: 50));

    final toolPrompt = find.byKey(const Key('day1-tool-prompt-centered-rock'));
    expect(toolPrompt, findsNothing);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyS);
    await tester.pump(const Duration(seconds: 2));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
    await tester.pump(const Duration(seconds: 5));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    await tester.pump(const Duration(seconds: 3));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    await tester.pump(const Duration(milliseconds: 50));
    expect(toolPrompt, findsOneWidget);
    expect(tester.getSize(toolPrompt), const Size(36, 36));
    final scene = tester.getRect(find.byKey(const Key('day1-topdown-scene')));
    expect(tester.getCenter(toolPrompt), scene.center);

    final rock = find.byKey(const Key('day1-object-rock-3'));
    final hold = await tester.startGesture(tester.getCenter(rock));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('day1-interaction-progress')), findsOneWidget);
    expect(toolPrompt, findsNothing);
    final animation = find.byKey(const Key('day1-tool-animation-rock'));
    expect(animation, findsOneWidget);
    expect(tester.getSize(animation).height, closeTo(35 * 68 / 71, 0.1));

    Image toolFrame() => tester.widget<Image>(
      find.descendant(of: animation, matching: find.byType(Image)),
    );

    final firstFrame = toolFrame().key;
    await tester.pump(const Duration(milliseconds: 250));
    expect(toolFrame().key, isNot(firstFrame));

    await tester.pump(const Duration(milliseconds: 1750));
    await hold.up();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('เก็บหินได้ 1 ก้อน'), findsOneWidget);
    expect(animation, findsNothing);
    expect(toolPrompt, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nearby trees show an axe and use the chopping sprite sheet', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const MaterialApp(home: Day1Screen()));
    await tester.pump();
    await tester.tap(find.byKey(const Key('day1-acknowledge-button')));
    await tester.pump(const Duration(milliseconds: 50));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyS);
    await tester.pump(const Duration(seconds: 3));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.pump(const Duration(seconds: 4));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    await tester.pump(const Duration(milliseconds: 50));

    final toolPrompt = find.byKey(const Key('day1-tool-prompt-centered-tree'));
    expect(toolPrompt, findsOneWidget);
    expect(tester.getSize(toolPrompt), const Size(36, 36));
    final scene = tester.getRect(find.byKey(const Key('day1-topdown-scene')));
    expect(tester.getCenter(toolPrompt), scene.center);
    final axeArt = find.byKey(const Key('day1-centered-axe-art'));
    expect(tester.getCenter(axeArt), tester.getCenter(toolPrompt));

    final tree = find.byKey(const Key('day1-object-tree-2'));
    final hold = await tester.startGesture(tester.getCenter(tree));
    await tester.pump(const Duration(milliseconds: 100));
    expect(toolPrompt, findsNothing);
    final animation = find.byKey(const Key('day1-tool-animation-tree'));
    expect(animation, findsOneWidget);
    expect(
      tester
          .widget<Image>(
            find.descendant(of: animation, matching: find.byType(Image)),
          )
          .image,
      isA<AssetImage>().having(
        (image) => image.assetName,
        'assetName',
        'photo/axeSwing.png',
      ),
    );

    await hold.up();
    await tester.pump(const Duration(milliseconds: 50));
    expect(animation, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('day one keyboard controls animate and preserve facing', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Day1Screen()));
    await tester.pump();
    await tester.tap(find.byKey(const Key('day1-acknowledge-button')));
    await tester.pump(const Duration(milliseconds: 50));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump(const Duration(milliseconds: 50));

    final sprite = tester.widget<PlayerSpriteSheet>(
      find.byType(PlayerSpriteSheet),
    );
    expect(sprite.motion, PlayerMotionState.run);
    expect(sprite.direction, PlayerDirection8.down);

    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump(const Duration(milliseconds: 50));
    final stoppedSprite = tester.widget<PlayerSpriteSheet>(
      find.byType(PlayerSpriteSheet),
    );
    expect(stoppedSprite.motion, PlayerMotionState.idle);
    expect(stoppedSprite.direction, PlayerDirection8.down);
    expect(tester.takeException(), isNull);
  });

  testWidgets('news anchor is centered and clear of the bottom strip', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: NewsIntroPage()));
    await tester.pump();

    final sceneRect = tester.getRect(find.byKey(const Key('newsroom-scene')));
    final anchorRect = tester.getRect(
      find.byKey(const Key('news-anchor-group')),
    );
    final emergencyRect = tester.getRect(
      find.byKey(const Key('news-emergency-card')),
    );
    final anchorImage = tester.widget<Image>(
      find.byKey(const Key('news-anchor-image')),
    );
    final eventImage = tester.widget<Image>(
      find.byKey(const Key('news-event-image')),
    );

    expect(anchorRect.center.dy, closeTo(emergencyRect.center.dy, 1));
    expect(anchorRect.bottom, lessThanOrEqualTo(sceneRect.bottom - 9));
    expect(anchorImage.image, isA<AssetImage>());
    expect(
      (anchorImage.image as AssetImage).assetName,
      'assets/images/news_anchor.webp',
    );
    expect(eventImage.image, isA<AssetImage>());
    expect(
      (eventImage.image as AssetImage).assetName,
      'assets/images/news_anchor.gif',
    );
  });

  testWidgets('newsroom scene fits a phone and keeps only the event image', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const MaterialApp(home: NewsIntroPage()));
    await tester.pump();

    final scene = find.byKey(const Key('newsroom-scene'));
    final eventCard = find.byKey(const Key('news-emergency-card'));
    final eventImage = find.byKey(const Key('news-event-image'));
    final sceneRect = tester.getRect(scene);
    final cardRect = tester.getRect(eventCard);
    final imageRect = tester.getRect(eventImage);

    expect(sceneRect.left, greaterThanOrEqualTo(0));
    expect(sceneRect.right, lessThanOrEqualTo(390));
    expect(imageRect.left, closeTo(cardRect.left, 1));
    expect(imageRect.right, closeTo(cardRect.right, 1));
    expect(
      find.descendant(of: eventCard, matching: find.text('ถ่ายทอดสด')),
      findsNothing,
    );
    expect(
      find.descendant(of: eventCard, matching: find.text('ภาพเหตุการณ์')),
      findsNothing,
    );
    final layoutError = tester.takeException();
    expect(layoutError, isNull);
  });

  testWidgets(
    'legacy menu presents the minigame and puzzle in separate channels',
    (tester) async {
      await _openLegacyMenu(tester);

      _expectLegacyMenu(tester);
    },
  );

  testWidgets('fire decision demo scores correct choices', (tester) async {
    await _openLegacyMenu(tester);

    final fireDemoButton = find.byKey(const Key('fire-demo-button'));
    await tester.ensureVisible(fireDemoButton);
    await tester.pumpAndSettle();
    await tester.tap(fireDemoButton);
    await tester.pumpAndSettle();

    expect(find.text('สถานการณ์ 1 / 3'), findsOneWidget);
    await _answerAndContinue(tester, answerIndex: 0);
    expect(find.text('สถานการณ์ 2 / 3'), findsOneWidget);

    await _answerAndContinue(tester, answerIndex: 1);
    expect(find.text('สถานการณ์ 3 / 3'), findsOneWidget);

    await _answerAndContinue(tester, answerIndex: 2);
    expect(find.text('คุณตอบถูก 3 จาก 3 สถานการณ์'), findsOneWidget);
    expect(find.byKey(const Key('quiz-retry-button')), findsOneWidget);
  });

  testWidgets('fire level reaches the debris runner through the exit', (
    tester,
  ) async {
    await _openLegacyMenu(tester);

    final runnerButton = find.byKey(const Key('runner-card-button'));
    await tester.ensureVisible(runnerButton);
    await tester.pumpAndSettle();
    await tester.tap(runnerButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      find.text('เหตุการณ์จำลอง: ไฟไหม้ในอาคาร เดินตามลูกศรไปยังประตู'),
      findsOneWidget,
    );

    final joystick = find.byKey(const Key('room-virtual-joystick'));
    await tester.ensureVisible(joystick);
    await tester.pump();
    final gesture = await tester.startGesture(tester.getCenter(joystick));
    await gesture.moveBy(const Offset(0, -80));
    await tester.pump();

    for (var frame = 0; frame < 180; frame++) {
      if (find.text('ด่านไฟ · หนีออกจากอาคาร').evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 16));
    }

    await gesture.up();
    await tester.pump();

    expect(find.text('ด่านไฟ · หนีออกจากอาคาร'), findsOneWidget);

    for (var step = 0; step < 11; step++) {
      await tester.tap(find.byIcon(Icons.arrow_forward));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tap(find.text('ตรวจประตู'));
    await tester.pump();
    await tester.tap(find.text('ช่วย / เก็บ / เปิด'));
    await tester.pump(const Duration(seconds: 1));

    for (var frame = 0; frame < 180; frame++) {
      if (find.text('วิ่งฝ่าซากไปจุดปลอดภัย').evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(find.text('วิ่งฝ่าซากไปจุดปลอดภัย'), findsOneWidget);
    expect(find.byKey(const Key('runner-jump-button')), findsOneWidget);

    final gameWidget = tester.widget<GameWidget<EarthquakeEscapeGame>>(
      find.byType(GameWidget<EarthquakeEscapeGame>),
    );
    final game = gameWidget.game!;
    final jumpedObstacles = <DebrisObstacle>{};
    final obstacleHeights = <double>{};
    var sawEscapeDoor = false;

    for (var frame = 0; frame < 1400; frame++) {
      for (final obstacle in game.children.whereType<DebrisObstacle>()) {
        obstacleHeights.add(obstacle.height);
        if (!jumpedObstacles.contains(obstacle) &&
            obstacle.x <= 170 &&
            obstacle.x > 80) {
          if (game.jump()) {
            jumpedObstacles.add(obstacle);
          }
        }
      }

      if (find.text('YOU ESCAPED DAY 1').evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 16));
      sawEscapeDoor |= game.children.whereType<EscapeDoor>().isNotEmpty;
      if (game.isFinished) break;
    }

    expect(obstacleHeights, containsAll([48.0, 64.0, 80.0]));
    expect(
      game.score,
      6,
      reason: 'finished=${game.isFinished}, jumped=${jumpedObstacles.length}',
    );
    expect(game.isFinished, isTrue);
    expect(
      sawEscapeDoor,
      isTrue,
      reason: 'score=${game.score}, jumped=${jumpedObstacles.length}',
    );
    expect(find.text('YOU ESCAPED DAY 1'), findsOneWidget);
    expect(find.byKey(const Key('level-2-start-button')), findsNothing);

    await tester.tap(find.byKey(const Key('level-complete-home-button')));
    await tester.pumpAndSettle();
    expect(find.text('เริ่มด่าน 2'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('flood-level-button')))
          .onPressed,
      isNotNull,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('flood_level_unlocked'), isTrue);

    await tester.pumpWidget(const EscapeApp(key: ValueKey('restarted-app')));
    await tester.pumpAndSettle();
    await _openLegacyMenu(tester);
    expect(find.text('เริ่มด่าน 2'), findsOneWidget);

    final floodButton = find.byKey(const Key('flood-level-button'));
    await tester.ensureVisible(floodButton);
    await tester.pumpAndSettle();
    expect(floodButton.hitTestable(), findsOneWidget);
    await tester.tap(floodButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(FloodEscapeScreen), findsOneWidget);
    expect(find.text('ด่าน 2: น้ำท่วม'), findsOneWidget);
    expect(find.text('ระดับน้ำ'), findsOneWidget);
    expect(find.text('เกาะกำแพง'), findsOneWidget);

    for (var step = 0; step < 5; step++) {
      await tester.tap(find.byTooltip('เดินขวา'));
      await tester.pump();
    }
    await tester.tap(find.text('ปีนขึ้น'));
    await tester.pump();
    await tester.tap(find.text('ปีนลง'));
    await tester.pump();
    expect(find.text('ลงถึงพื้นแล้ว ระวังระดับน้ำ'), findsOneWidget);

    for (var step = 0; step < 3; step++) {
      await tester.tap(find.text('ปีนขึ้น'));
      await tester.pump();
    }
    expect(find.text('ฉากสะพานสูง'), findsOneWidget);
    expect(find.text('กระโดด'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bridge-left')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byKey(const ValueKey('bridge-right')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.byKey(const ValueKey('bridge-left')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));

    expect(
      find.text('ปีนถึงยอดตึกใน 10 วินาที รับรางวัล 500 ฿'),
      findsOneWidget,
    );
  });
}

Future<void> _openLegacyMenu(WidgetTester tester) async {
  await tester.pumpWidget(const EscapeApp());
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('legacy-menu-expansion')));
  await tester.pumpAndSettle();
  final oldMenuButton = find.byKey(const Key('open-legacy-menu-button'));
  await tester.ensureVisible(oldMenuButton);
  await tester.tap(oldMenuButton);
  await tester.pumpAndSettle();
}

void _expectLegacyMenu(WidgetTester tester) {
  expect(find.text('LEVEL 01 · FIRE ESCAPE'), findsOneWidget);
  expect(find.text('LEVEL 02 · FLOOD ESCAPE'), findsOneWidget);
  expect(find.text('CHANNEL 02 · PUZZLE'), findsOneWidget);
  expect(find.text('ด่านหนีไฟ'), findsOneWidget);
  expect(find.text('ด่านน้ำท่วม'), findsOneWidget);
  expect(find.text('พัซเซิลตอบคำถาม'), findsOneWidget);
  expect(find.byKey(const Key('runner-card-button')), findsOneWidget);
  expect(find.text('ล็อก · ผ่านด่าน 1 ก่อน'), findsOneWidget);
  expect(
    tester
        .widget<OutlinedButton>(find.byKey(const Key('flood-level-button')))
        .onPressed,
    isNull,
  );
  expect(find.byKey(const Key('fire-demo-button')), findsOneWidget);
}

Future<void> _answerAndContinue(
  WidgetTester tester, {
  required int answerIndex,
}) async {
  final answer = find.byKey(Key('answer-$answerIndex'));
  await tester.ensureVisible(answer);
  await tester.tap(answer);
  await tester.pumpAndSettle();

  final nextButton = find.byKey(const Key('scenario-next-button'));
  await tester.ensureVisible(nextButton);
  await tester.tap(nextButton);
  await tester.pumpAndSettle();
}
