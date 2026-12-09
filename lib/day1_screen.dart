import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'player_sprite.dart';
import 'virtual_joystick.dart';

/// เกมเอาชีวิตรอด Day 1 มุมมอง Top-Down ใช้เฉพาะวิดเจ็ตมาตรฐานของ Flutter
class Day1Screen extends StatefulWidget {
  const Day1Screen({super.key, this.onEnterDayTwo});

  final VoidCallback? onEnterDayTwo;

  @override
  State<Day1Screen> createState() => _Day1ScreenState();
}

enum _Phase { briefing, day, night, summary, gameOver }

enum _ObjectKind { tree, rock, table, radio }

enum _MovementMode { sceneDrag, circularJoystick }

enum _HouseDamageState { intact, damaged }

enum _FurnitureKind { bed, wardrobe, radioStand, rug, plant, lamp }

class _FurnitureModel {
  const _FurnitureModel({
    required this.id,
    required this.kind,
    required this.position,
    required this.size,
  });

  final String id;
  final _FurnitureKind kind;
  final Offset position;
  final Size size;

  Rect get intactHitbox =>
      Rect.fromCenter(center: position, width: size.width, height: size.height);

  Rect get damagedHitbox {
    if (kind == _FurnitureKind.rug) return Rect.zero;
    if (kind == _FurnitureKind.plant || kind == _FurnitureKind.lamp) {
      return Rect.fromCenter(
        center: position,
        width: size.width * 0.55,
        height: size.height * 0.55,
      );
    }
    return Rect.fromCenter(
      center: position,
      width: size.width * 0.72,
      height: size.height * 0.72,
    );
  }
}

class _WorldObject {
  const _WorldObject({
    required this.id,
    required this.kind,
    required this.position,
  });

  final String id;
  final _ObjectKind kind;
  final Offset position;
}

class _FallingDebris {
  const _FallingDebris({required this.position, required this.speed});

  final Offset position;
  final double speed;
}

class _Day1ScreenState extends State<Day1Screen> {
  static const double _mapWidth = 1600;
  static const double _mapHeight = 1400;
  static const String _rockAssetPath = 'photo/rocks/rocks/rocks.png';
  static const String _treeAssetPath = 'photo/plant repack.png';
  static const double _treeReferenceWidth = 416;
  static const double _treeReferenceHeight = 416;
  static const Map<String, int> _treeSpriteIndexByObjectId = {
    'tree-1': 0,
    'tree-2': 2,
    'tree-3': 1,
    'tree-4': 0,
  };
  static const Rect _house = Rect.fromLTWH(590, 490, 420, 350);
  static const Offset _tablePosition = Offset(800, 700);
  static const Rect _doorway = Rect.fromLTWH(750, 826, 100, 25);
  static const double _houseCameraZoom = 1.24;
  static const double _outsideCameraZoom = 1.0;
  static const double _houseExitHysteresis = 34;
  static const double _cameraTransition = 0.14;
  static const double _darknessTransition = 0.065;
  static const double _outsideDarknessOpacity = 0.88;
  static const double _playerRadius = 16;
  static const double _interactionRadius = 105;
  static const double _dayDuration = 45;
  static const double _nightDuration = 30;
  static const String _bedsSpritePath =
      'photo/pixelinterior_BR_v1.1/beds_BR.png';
  static const String _wardrobesSpritePath =
      'photo/pixelinterior_BR_v1.1/wardrobes_BR.png';
  static const Rect _bedSpriteRect = Rect.fromLTWH(16, 24, 32, 56);
  static const Rect _wardrobeSpriteRect = Rect.fromLTWH(16, 32, 48, 64);

  static const List<_FurnitureModel> _furniture = [
    _FurnitureModel(
      id: 'bed',
      kind: _FurnitureKind.bed,
      position: Offset(950, 604),
      size: Size(48, 84),
    ),
    _FurnitureModel(
      id: 'wardrobe',
      kind: _FurnitureKind.wardrobe,
      position: Offset(850, 562),
      size: Size(60, 80),
    ),
    _FurnitureModel(
      id: 'radio-stand',
      kind: _FurnitureKind.radioStand,
      position: Offset(660, 570),
      size: Size(90, 70),
    ),
    _FurnitureModel(
      id: 'rug',
      kind: _FurnitureKind.rug,
      position: Offset(800, 798),
      size: Size(76, 44),
    ),
    _FurnitureModel(
      id: 'plant',
      kind: _FurnitureKind.plant,
      position: Offset(795, 580),
      size: Size(50, 50),
    ),
    _FurnitureModel(
      id: 'lamp',
      kind: _FurnitureKind.lamp,
      position: Offset(900, 568),
      size: Size(42, 54),
    ),
  ];

  static const List<_WorldObject> _objects = [
    _WorldObject(
      id: 'tree-1',
      kind: _ObjectKind.tree,
      position: Offset(310, 340),
    ),
    _WorldObject(
      id: 'tree-2',
      kind: _ObjectKind.tree,
      position: Offset(430, 1030),
    ),
    _WorldObject(
      id: 'tree-3',
      kind: _ObjectKind.tree,
      position: Offset(1160, 360),
    ),
    _WorldObject(
      id: 'tree-4',
      kind: _ObjectKind.tree,
      position: Offset(1270, 1010),
    ),
    _WorldObject(
      id: 'rock-1',
      kind: _ObjectKind.rock,
      position: Offset(250, 760),
    ),
    _WorldObject(
      id: 'rock-2',
      kind: _ObjectKind.rock,
      position: Offset(1080, 1110),
    ),
    _WorldObject(
      id: 'rock-3',
      kind: _ObjectKind.rock,
      position: Offset(1290, 670),
    ),
    _WorldObject(
      id: 'table',
      kind: _ObjectKind.table,
      position: _tablePosition,
    ),
    _WorldObject(
      id: 'radio',
      kind: _ObjectKind.radio,
      position: Offset(660, 570),
    ),
  ];

  final Random _random = Random();
  final Set<String> _collectedObjects = <String>{};
  final Map<String, int> _rockSpriteIndexByObjectId = <String, int>{};
  final Set<LogicalKeyboardKey> _pressedMovementKeys = <LogicalKeyboardKey>{};
  final List<_FallingDebris> _debris = <_FallingDebris>[];
  Timer? _gameTimer;
  late final FocusNode _movementFocusNode;
  ui.Image? _rockSheetImage;
  Object? _rockSheetError;
  ui.Image? _treeSheetImage;
  Object? _treeSheetError;
  ui.Image? _bedsSprite;
  ui.Image? _wardrobesSprite;

  _Phase _phase = _Phase.briefing;
  Offset _playerPosition = const Offset(800, 750);
  Offset _joystick = Offset.zero;
  _MovementMode _movementMode = _MovementMode.circularJoystick;
  Offset? _sceneDragStart;
  PlayerDirection8 _playerDirection = PlayerDirection8.down;
  double _secondsLeft = _dayDuration;
  double _interactionProgress = 0;
  double _interactionSeconds = 0;
  String? _activeObjectId;
  int _wood = 0;
  int _stone = 0;
  int _hp = 100;
  int _earthquakeElapsed = 0;
  int _knockedDownTicks = 0;
  double _spriteElapsed = 0;
  bool _isMoving = false;
  bool _isSheltering = false;
  bool _tableReinforced = false;
  bool _windowBroken = false;
  bool _boundaryWarningShown = false;
  Offset _shakeOffset = Offset.zero;
  Offset _cameraCenter = const Offset(800, 750);
  double _cameraZoom = _houseCameraZoom;
  double _outsideDarkness = 0;
  bool _isInsideHouse = true;
  int _houseCameraCooldownTicks = 0;
  _HouseDamageState _houseDamageState = _HouseDamageState.intact;

  @override
  void initState() {
    super.initState();
    _movementFocusNode = FocusNode();
    _isInsideHouse = _house.contains(_playerPosition);
    _cameraCenter = _playerPosition;
    _cameraZoom = _isInsideHouse ? _houseCameraZoom : _outsideCameraZoom;
    for (final object in _objects) {
      if (object.kind == _ObjectKind.rock) {
        _rockSpriteIndexByObjectId[object.id] = _random.nextInt(7);
      }
    }
    _loadRockSheet();
    _loadTreeSheet();
    _loadInteriorSprites();
    _gameTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      _updateGame();
    });
  }

  Future<ui.Image?> _loadInteriorSprite(String path) async {
    ui.Codec? codec;
    try {
      final data = await rootBundle.load(path);
      codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final image = (await codec.getNextFrame()).image;
      if (!mounted) {
        image.dispose();
        return null;
      }
      return image;
    } catch (error, stackTrace) {
      debugPrint('Failed to load interior sprite from $path: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    } finally {
      codec?.dispose();
    }
  }

  Future<void> _loadInteriorSprites() async {
    final beds = await _loadInteriorSprite(_bedsSpritePath);
    final wardrobes = await _loadInteriorSprite(_wardrobesSpritePath);
    if (!mounted) {
      beds?.dispose();
      wardrobes?.dispose();
      return;
    }

    setState(() {
      _bedsSprite = beds;
      _wardrobesSprite = wardrobes;
    });
  }

  Future<void> _loadTreeSheet() async {
    ui.Codec? codec;
    try {
      final data = await rootBundle.load(_treeAssetPath);
      codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final image = (await codec.getNextFrame()).image;
      if (!_validateTreeSpriteRects(image)) {
        image.dispose();
        throw StateError('Tree sprite Rects are outside the source image.');
      }
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() => _treeSheetImage = image);
    } catch (error, stackTrace) {
      debugPrint('Failed to load tree sprites from $_treeAssetPath: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _treeSheetError = error);
    } finally {
      codec?.dispose();
    }
  }

  Future<void> _loadRockSheet() async {
    ui.Codec? codec;
    try {
      final data = await rootBundle.load(_rockAssetPath);
      codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final image = (await codec.getNextFrame()).image;
      if (!_validateRockSpriteRects(image)) {
        image.dispose();
        throw StateError('Rock sprite Rects are outside the source image.');
      }
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() => _rockSheetImage = image);
    } catch (error, stackTrace) {
      debugPrint('Failed to load rock sprites from $_rockAssetPath: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _rockSheetError = error);
    } finally {
      codec?.dispose();
    }
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _movementFocusNode.dispose();
    _rockSheetImage?.dispose();
    _treeSheetImage?.dispose();
    _bedsSprite?.dispose();
    _wardrobesSprite?.dispose();
    super.dispose();
  }

  List<Rect> _treeSpriteRectsForImage(ui.Image image) {
    final scaleX = image.width / _treeReferenceWidth;
    final scaleY = image.height / _treeReferenceHeight;
    return [
      Rect.fromLTWH(0, 0, 68 * scaleX, 158 * scaleY),
      Rect.fromLTWH(201 * scaleX, 143 * scaleY, 84 * scaleX, 145 * scaleY),
      Rect.fromLTWH(130 * scaleX, 290 * scaleY, 90 * scaleX, 125 * scaleY),
    ];
  }

  bool _validateTreeSpriteRects(ui.Image image) {
    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    final rects = _treeSpriteRectsForImage(image);
    if (rects.length != 3) return false;
    for (final rect in rects) {
      if (rect.width <= 0 ||
          rect.height <= 0 ||
          rect.left < 0 ||
          rect.top < 0 ||
          rect.right > imgW ||
          rect.bottom > imgH) {
        return false;
      }
    }
    return true;
  }

  List<Rect> _rockSpriteRectsForImage(ui.Image image) {
    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    final bandTop = imgH * (1 / 4);
    final bandHeight = imgH * (1 / 4);
    final cellWidth = imgW / 16;
    final cellHeight = imgH / 16;
    final lowerRowTop = bandTop + cellHeight;

    return [
      Rect.fromLTWH(0, bandTop, cellWidth, cellHeight),
      Rect.fromLTWH(cellWidth, bandTop, cellWidth, cellHeight),
      Rect.fromLTWH(cellWidth * 2, bandTop, cellWidth, cellHeight),
      Rect.fromLTWH(0, lowerRowTop, cellWidth, cellHeight),
      Rect.fromLTWH(cellWidth, lowerRowTop, cellWidth, cellHeight),
      Rect.fromLTWH(cellWidth * 2, lowerRowTop, cellWidth, cellHeight),
      Rect.fromLTWH(cellWidth * 3, lowerRowTop, cellWidth, cellHeight),
    ].where((rect) => rect.bottom <= bandTop + bandHeight).toList();
  }

  bool _validateRockSpriteRects(ui.Image image) {
    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    final bandTop = imgH * (1 / 4);
    final bandBottom = bandTop + imgH * (1 / 4);
    final rects = _rockSpriteRectsForImage(image);
    if (rects.length != 7) return false;
    for (final rect in rects) {
      if (rect.width <= 0 ||
          rect.height <= 0 ||
          rect.left < 0 ||
          rect.top < 0 ||
          rect.right > imgW ||
          rect.bottom > imgH ||
          rect.top < bandTop ||
          rect.bottom > bandBottom ||
          rect.right > imgW / 2) {
        return false;
      }
    }
    return true;
  }

  bool get _isShaking => _phase == _Phase.night && _earthquakeElapsed % 7 < 4;

  _ObjectKind? get _activeToolKind {
    final activeObjectId = _activeObjectId;
    if (activeObjectId == null) return null;
    return _objects.firstWhere((object) => object.id == activeObjectId).kind;
  }

  _ObjectKind? get _nearbyToolKind {
    if (_phase != _Phase.day || _activeObjectId != null) return null;

    _WorldObject? nearestObject;
    var nearestDistance = _interactionRadius;
    for (final object in _objects) {
      if ((object.kind != _ObjectKind.tree &&
              object.kind != _ObjectKind.rock) ||
          _collectedObjects.contains(object.id)) {
        continue;
      }

      final distance = (object.position - _playerPosition).distance;
      if (distance <= nearestDistance) {
        nearestObject = object;
        nearestDistance = distance;
      }
    }
    return nearestObject?.kind;
  }

  void _updateGame() {
    if (!mounted || (_phase != _Phase.day && _phase != _Phase.night)) return;

    setState(() {
      final movement = _movementDirection;
      final movementSample = resolvePlayerMovement(movement, _playerDirection);
      _playerDirection = movementSample.direction;
      final nextIsMoving = movementSample.isMoving && _knockedDownTicks == 0;
      if (nextIsMoving) _movePlayer(movement);
      if (nextIsMoving != _isMoving) _spriteElapsed = 0;
      _isMoving = nextIsMoving;
      _spriteElapsed = _isMoving ? _spriteElapsed + 0.05 : 0;
      if (_houseCameraCooldownTicks > 0) {
        _houseCameraCooldownTicks--;
      }
      _updateHouseCamera();

      if (_knockedDownTicks > 0) _knockedDownTicks--;

      if (_activeObjectId != null) {
        _interactionSeconds += 0.05;
        _interactionProgress = (_interactionSeconds / 2).clamp(0, 1);
        if (_interactionSeconds >= 2) {
          _completeInteraction(_activeObjectId!);
          _activeObjectId = null;
          _interactionSeconds = 0;
          _interactionProgress = 0;
        }
      }

      if (_phase == _Phase.day) {
        _secondsLeft -= 0.05;
        if (_secondsLeft <= 0) _startNight();
      } else {
        _updateNight();
      }
    });
  }

  void _movePlayer(Offset movement) {
    const speed = 5.0;
    final delta = movement * speed;

    _tryMoveTo(Offset(_playerPosition.dx + delta.dx, _playerPosition.dy));
    _tryMoveTo(Offset(_playerPosition.dx, _playerPosition.dy + delta.dy));

    if ((_playerPosition - _tablePosition).distance > _interactionRadius) {
      _isSheltering = false;
    }

    if (_playerPosition.dx > _playerRadius + 10 &&
        _playerPosition.dx < _mapWidth - _playerRadius - 10 &&
        _playerPosition.dy > _playerRadius + 10 &&
        _playerPosition.dy < _mapHeight - _playerRadius - 10) {
      _boundaryWarningShown = false;
    }
  }

  void _updateHouseCamera() {
    if (_houseCameraCooldownTicks == 0) {
      if (_isInsideHouse) {
        final exitBounds = _house.inflate(_houseExitHysteresis);
        if (!exitBounds.contains(_playerPosition)) {
          _isInsideHouse = false;
          _houseCameraCooldownTicks = 18;
        }
      } else {
        final entryBounds = Rect.fromLTWH(
          _house.left + 20,
          _house.top + 20,
          _house.width - 40,
          _house.height - 20,
        );
        final doorwayBounds = _doorway.inflate(14);
        if (entryBounds.contains(_playerPosition) ||
            doorwayBounds.contains(_playerPosition)) {
          _isInsideHouse = true;
          _houseCameraCooldownTicks = 18;
        }
      }
    }

    final targetCenter = _playerPosition;
    final targetZoom = _isInsideHouse ? _houseCameraZoom : _outsideCameraZoom;
    _cameraCenter = Offset(
      _lerp(_cameraCenter.dx, targetCenter.dx, _cameraTransition),
      _lerp(_cameraCenter.dy, targetCenter.dy, _cameraTransition),
    );
    _cameraZoom = _lerp(_cameraZoom, targetZoom, _cameraTransition);

    final targetDarkness = _isInsideHouse && _cameraZoom >= 1.18
        ? _outsideDarknessOpacity
        : 0.0;
    _outsideDarkness = _lerp(
      _outsideDarkness,
      targetDarkness,
      _darknessTransition,
    );
    if (_outsideDarkness < 0.005) _outsideDarkness = 0;
  }

  double _lerp(double from, double to, double amount) {
    return from + (to - from) * amount;
  }

  Offset get _keyboardDirection {
    final left =
        _pressedMovementKeys.contains(LogicalKeyboardKey.arrowLeft) ||
        _pressedMovementKeys.contains(LogicalKeyboardKey.keyA);
    final right =
        _pressedMovementKeys.contains(LogicalKeyboardKey.arrowRight) ||
        _pressedMovementKeys.contains(LogicalKeyboardKey.keyD);
    final up =
        _pressedMovementKeys.contains(LogicalKeyboardKey.arrowUp) ||
        _pressedMovementKeys.contains(LogicalKeyboardKey.keyW);
    final down =
        _pressedMovementKeys.contains(LogicalKeyboardKey.arrowDown) ||
        _pressedMovementKeys.contains(LogicalKeyboardKey.keyS);
    var direction = Offset(
      (right ? 1 : 0) - (left ? 1 : 0),
      (down ? 1 : 0) - (up ? 1 : 0),
    );
    if (direction.distance > 1) direction /= direction.distance;
    return direction;
  }

  Offset get _movementDirection {
    final direction = _joystick + _keyboardDirection;
    if (direction.distance > 1) return direction / direction.distance;
    return direction;
  }

  KeyEventResult _handleMovementKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    const movementKeys = [
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.keyW,
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyS,
      LogicalKeyboardKey.keyD,
    ];
    if (!movementKeys.contains(key)) {
      return KeyEventResult.ignored;
    }
    if (_phase != _Phase.day && _phase != _Phase.night) {
      if (event is KeyUpEvent) _pressedMovementKeys.remove(key);
      return KeyEventResult.ignored;
    }

    final previousDirection = _keyboardDirection;
    if (event is KeyUpEvent) {
      _pressedMovementKeys.remove(key);
    } else {
      _pressedMovementKeys.add(key);
    }
    if (_keyboardDirection != previousDirection) {
      setState(() {});
    }
    return KeyEventResult.handled;
  }

  void _handleMovementFocusChanged(bool hasFocus) {
    if (hasFocus || _pressedMovementKeys.isEmpty) return;
    _pressedMovementKeys.clear();
  }

  void _tryMoveTo(Offset next) {
    final bounded = Offset(
      next.dx.clamp(_playerRadius + 10, _mapWidth - _playerRadius - 10),
      next.dy.clamp(_playerRadius + 10, _mapHeight - _playerRadius - 10),
    );
    if (bounded != next) {
      _showBoundaryWarning();
      return;
    }
    if (!_canPlayerOccupy(bounded)) return;
    _playerPosition = bounded;
  }

  bool _canPlayerOccupy(Offset position) {
    final playerRect = Rect.fromCircle(
      center: position,
      radius: _playerRadius - 2,
    );

    final wallRects = <Rect>[
      Rect.fromLTWH(_house.left - 10, _house.top - 10, _house.width, 20),
      Rect.fromLTWH(_house.left - 10, _house.top - 10, 20, _house.height + 20),
      Rect.fromLTWH(_house.right - 10, _house.top - 10, 20, _house.height + 20),
      Rect.fromLTWH(
        _house.left - 10,
        _house.bottom - 10,
        _doorway.left - _house.left,
        20,
      ),
      Rect.fromLTWH(
        _doorway.right,
        _house.bottom - 10,
        _house.right - _doorway.right + 10,
        20,
      ),
    ];

    for (final wall in wallRects) {
      if (wall.inflate(_playerRadius).overlaps(playerRect)) {
        return false;
      }
    }
    for (final furniture in _furniture) {
      if (furniture.kind == _FurnitureKind.rug) continue;
      final hitbox = _houseDamageState == _HouseDamageState.damaged
          ? furniture.damagedHitbox
          : furniture.intactHitbox;
      if (hitbox.inflate(_playerRadius * 0.45).overlaps(playerRect)) {
        return false;
      }
    }
    return true;
  }

  void _showBoundaryWarning() {
    if (_boundaryWarningShown) return;
    _boundaryWarningShown = true;
    _showMessage(
      'พื้นที่นี้ห่างไกลเกินไป อันตรายเกินกว่าที่จะสำรวจไปไกลกว่าจากนี้ '
      '(ต้องอัปเกรดบ้านและอุปกรณ์ก่อน)',
    );
  }

  void _beginInteraction(_WorldObject object) {
    if (_phase != _Phase.day && _phase != _Phase.night) return;
    if (object.kind == _ObjectKind.radio) {
      _showMessage('วิทยุแจ้งเตือนแผ่นดินไหวระดับปานกลางในคืนนี้');
      return;
    }
    if ((object.position - _playerPosition).distance > _interactionRadius) {
      _showMessage('เข้าใกล้วัตถุก่อน จึงจะโต้ตอบได้');
      return;
    }
    if (_phase == _Phase.day &&
        object.kind != _ObjectKind.table &&
        _collectedObjects.contains(object.id)) {
      _showMessage('เก็บทรัพยากรจากจุดนี้แล้ว');
      return;
    }
    if (_phase == _Phase.night && object.kind != _ObjectKind.table) return;

    setState(() {
      _activeObjectId = object.id;
      _interactionSeconds = 0;
      _interactionProgress = 0;
      _playerDirection = resolvePlayerMovement(
        object.position - _playerPosition,
        _playerDirection,
      ).direction;
    });
  }

  void _endInteraction(String objectId) {
    if (_activeObjectId != objectId) return;
    setState(() {
      _activeObjectId = null;
      _interactionSeconds = 0;
      _interactionProgress = 0;
    });
  }

  void _completeInteraction(String objectId) {
    final object = _objects.firstWhere((entry) => entry.id == objectId);

    if (object.kind == _ObjectKind.tree) {
      _collectedObjects.add(object.id);
      _wood++;
      _showMessage('เก็บไม้ได้ 1 ชิ้น');
      return;
    }
    if (object.kind == _ObjectKind.rock) {
      _collectedObjects.add(object.id);
      _stone++;
      _showMessage('เก็บหินได้ 1 ก้อน');
      return;
    }

    if (_phase == _Phase.day) {
      if (_tableReinforced) {
        _showMessage('โต๊ะอาหารเสริมความแข็งแรงแล้ว');
      } else if (_wood < 2 || _stone < 1) {
        _showMessage('ต้องใช้ไม้ 2 ชิ้นและหิน 1 ก้อนเพื่อเสริมโต๊ะ');
      } else {
        _wood -= 2;
        _stone--;
        _tableReinforced = true;
        _showMessage('สำเร็จ! โต๊ะกลายเป็นจุดหลบภัยเสริมความแข็งแรง');
      }
    } else {
      _isSheltering = true;
      _showMessage('หลบใต้โต๊ะและยึดเกาะไว้จนกว่าแรงสั่นจะสงบ');
    }
  }

  void _startNight() {
    _phase = _Phase.night;
    _houseDamageState = _HouseDamageState.damaged;
    _secondsLeft = _nightDuration;
    _earthquakeElapsed = 0;
    _isSheltering = false;
    _debris.clear();
    _showMessage('แผ่นดินไหวกำลังเริ่ม! รีบหลบใต้โต๊ะอาหาร');
  }

  void _updateNight() {
    _secondsLeft -= 0.05;
    if (_secondsLeft <= 0) {
      _finishDay();
      return;
    }

    _shakeOffset = _isShaking
        ? Offset(
            (_random.nextDouble() - 0.5) * 8,
            (_random.nextDouble() - 0.5) * 8,
          )
        : Offset.zero;

    final wholeSeconds = (_nightDuration - _secondsLeft).floor();
    if (wholeSeconds != _earthquakeElapsed) {
      _earthquakeElapsed = wholeSeconds;
      if (_isShaking) {
        _spawnDebris();
        if (!_isSheltering && wholeSeconds % 2 == 0) {
          _takeDamage(12);
        }
      }
    }

    for (var index = _debris.length - 1; index >= 0; index--) {
      final item = _debris[index];
      final next = item.position.translate(0, item.speed);
      if ((next - _playerPosition).distance < 27) {
        if (!_isSheltering) {
          _takeDamage(18);
        }
        _debris.removeAt(index);
      } else if (next.dy > _playerPosition.dy + 300) {
        _debris.removeAt(index);
      } else {
        _debris[index] = _FallingDebris(position: next, speed: item.speed);
      }
    }
    if (_hp <= 0) _phase = _Phase.gameOver;
  }

  void _spawnDebris() {
    final viewX = _playerPosition.dx + (_random.nextDouble() - 0.5) * 460;
    final viewY = _playerPosition.dy - 260;
    _debris.add(
      _FallingDebris(
        position: Offset(
          viewX.clamp(40, _mapWidth - 40),
          viewY.clamp(40, _mapHeight - 40),
        ),
        speed: 5 + _random.nextDouble() * 3,
      ),
    );
  }

  void _takeDamage(int damage) {
    if (_isSheltering) return;
    _hp = max(0, _hp - damage);
    _knockedDownTicks = 12;
    if (_hp == 0) _phase = _Phase.gameOver;
  }

  void _finishDay() {
    _phase = _Phase.summary;
    _secondsLeft = 0;
    _windowBroken = true;
    _isSheltering = false;
    _joystick = Offset.zero;
    _pressedMovementKeys.clear();
  }

  void _acknowledgeRadio() {
    setState(() {
      _phase = _Phase.day;
      _secondsLeft = _dayDuration;
    });
  }

  void _restartDay() {
    setState(() {
      _phase = _Phase.briefing;
      _playerPosition = const Offset(800, 750);
      _joystick = Offset.zero;
      _pressedMovementKeys.clear();
      _isMoving = false;
      _spriteElapsed = 0;
      _playerDirection = PlayerDirection8.down;
      _cameraCenter = const Offset(800, 750);
      _cameraZoom = _houseCameraZoom;
      _outsideDarkness = 0;
      _isInsideHouse = true;
      _houseCameraCooldownTicks = 0;
      _houseDamageState = _HouseDamageState.intact;
      _secondsLeft = _dayDuration;
      _interactionProgress = 0;
      _interactionSeconds = 0;
      _activeObjectId = null;
      _wood = 0;
      _stone = 0;
      _hp = 100;
      _earthquakeElapsed = 0;
      _knockedDownTicks = 0;
      _isSheltering = false;
      _tableReinforced = false;
      _windowBroken = false;
      _boundaryWarningShown = false;
      _shakeOffset = Offset.zero;
      _collectedObjects.clear();
      _debris.clear();
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final nearbyToolKind = _nearbyToolKind;

    return Scaffold(
      backgroundColor: const Color(0xFF18252A),
      body: SafeArea(
        child: Column(
          children: [
            _buildStatusBar(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Focus(
                    focusNode: _movementFocusNode,
                    autofocus: true,
                    onKeyEvent: _handleMovementKey,
                    onFocusChange: _handleMovementFocusChanged,
                    child: Listener(
                      onPointerDown: (_) => _movementFocusNode.requestFocus(),
                      child: Stack(
                        key: const Key('day1-topdown-scene'),
                        clipBehavior: Clip.hardEdge,
                        children: [
                          Positioned.fill(
                            child: _movementMode == _MovementMode.sceneDrag
                                ? Listener(
                                    key: const Key('day1-virtual-joystick'),
                                    onPointerDown: (event) {
                                      if (_phase != _Phase.day &&
                                          _phase != _Phase.night) {
                                        return;
                                      }
                                      setState(() {
                                        _sceneDragStart = event.localPosition;
                                        _updateSceneDrag(event.localPosition);
                                      });
                                    },
                                    onPointerMove: (event) {
                                      if (_sceneDragStart != null &&
                                          (_phase == _Phase.day ||
                                              _phase == _Phase.night)) {
                                        setState(
                                          () => _updateSceneDrag(
                                            event.localPosition,
                                          ),
                                        );
                                      }
                                    },
                                    onPointerUp: (_) => setState(() {
                                      _sceneDragStart = null;
                                      _joystick = Offset.zero;
                                    }),
                                    onPointerCancel: (_) => setState(() {
                                      _sceneDragStart = null;
                                      _joystick = Offset.zero;
                                    }),
                                    child: _buildCameraMap(constraints.biggest),
                                  )
                                : _buildCameraMap(constraints.biggest),
                          ),
                          Positioned(
                            left: 0,
                            top: 0,
                            child: Semantics(
                              label: _isInsideHouse
                                  ? 'camera-inside-house'
                                  : 'camera-outside-house',
                              child: SizedBox(
                                key: Key(
                                  _isInsideHouse
                                      ? 'day1-camera-inside-house'
                                      : 'day1-camera-outside-house',
                                ),
                                width: 1,
                                height: 1,
                              ),
                            ),
                          ),
                          if (nearbyToolKind != null)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Center(
                                  child: Container(
                                    key: Key(
                                      'day1-tool-prompt-centered-${nearbyToolKind.name}',
                                    ),
                                    width: 36,
                                    height: 36,
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xE61B2926),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white70,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: _toolIcon(nearbyToolKind),
                                  ),
                                ),
                              ),
                            ),
                          if (_phase == _Phase.night)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: ColoredBox(
                                  color: const Color(0x88081225),
                                ),
                              ),
                            ),
                          if (_phase == _Phase.day || _phase == _Phase.night)
                            _movementMode == _MovementMode.circularJoystick
                                ? _buildCircularJoystick()
                                : Positioned(
                                    left: 14,
                                    right: 14,
                                    bottom: 14,
                                    child: IgnorePointer(
                                      child: Align(
                                        alignment: Alignment.bottomLeft,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xCC142326),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: const Text(
                                            'กดและลากเมาส์ในฉากเพื่อเดิน',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                          if (_phase == _Phase.night)
                            Positioned(
                              top: 12,
                              left: 12,
                              child: _nightStatus(),
                            ),
                          if (_phase == _Phase.briefing) _buildBriefing(),
                          if (_phase == _Phase.summary) _buildSummary(),
                          if (_phase == _Phase.gameOver) _buildGameOver(),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBar() {
    final isWide = MediaQuery.sizeOf(context).width > 650;
    final phase = switch (_phase) {
      _Phase.briefing => 'เช้า',
      _Phase.day => 'กลางวัน',
      _Phase.night => 'กลางคืน',
      _Phase.summary => 'สรุปผล',
      _Phase.gameOver => 'จบเกม',
    };

    return Container(
      key: const Key('day1-status-bar'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 14 : 8, vertical: 8),
      color: const Color(0xFF18252A),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 7,
        spacing: 8,
        children: [
          _statusChip('DAY 1 · $phase', const Color(0xFF315D4A)),
          _statusChip(
            'เวลา ${_secondsLeft.ceil().toString().padLeft(2, '0')} วิ',
            const Color(0xFF715039),
          ),
          SizedBox(width: isWide ? 150 : 96, child: _healthBar()),
          _statusChip('🪵 $_wood   🪨 $_stone', const Color(0xFF354D59)),
        ],
      ),
    );
  }

  Widget _statusChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _healthBar() {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF354047),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          const Icon(Icons.favorite, color: Color(0xFFE56D62), size: 15),
          const SizedBox(width: 5),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: _hp / 100,
                minHeight: 8,
                backgroundColor: const Color(0xFF5C3C3A),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFE56D62)),
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '$_hp%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraMap(Size viewport) {
    var cameraWorldCenter = _cameraCenter;
    if (_isInsideHouse) {
      final visibleWidth = viewport.width / _cameraZoom;
      final visibleHeight = viewport.height / _cameraZoom;
      var cameraX = cameraWorldCenter.dx;
      var cameraY = cameraWorldCenter.dy;
      if (visibleWidth + 80 <= _house.width) {
        cameraX = cameraX
            .clamp(
              _house.left + visibleWidth / 2,
              _house.right - visibleWidth / 2,
            )
            .toDouble();
      }
      if (visibleHeight + 80 <= _house.height) {
        cameraY = cameraY
            .clamp(
              _house.top + visibleHeight / 2,
              _house.bottom - visibleHeight / 2,
            )
            .toDouble();
      }
      cameraWorldCenter = Offset(cameraX, cameraY);
    }

    final cameraLeft =
        viewport.width / 2 -
        cameraWorldCenter.dx * _cameraZoom +
        _shakeOffset.dx;
    final cameraTop =
        viewport.height / 2 -
        cameraWorldCenter.dy * _cameraZoom +
        _shakeOffset.dy;
    final scaledMapWidth = _mapWidth * _cameraZoom;
    final scaledMapHeight = _mapHeight * _cameraZoom;
    final clampedLeft = cameraLeft
        .clamp(viewport.width - scaledMapWidth, 0)
        .toDouble();
    final clampedTop = cameraTop
        .clamp(viewport.height - scaledMapHeight, 0)
        .toDouble();
    final isNight = _phase == _Phase.night;
    final playerPosition = _playerPosition;

    return ClipRect(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: clampedLeft,
            top: clampedTop,
            width: scaledMapWidth,
            height: scaledMapHeight,
            child: Transform.scale(
              alignment: Alignment.topLeft,
              scale: _cameraZoom,
              child: SizedBox(
                width: _mapWidth,
                height: _mapHeight,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _MapPainter(
                          house: _house,
                          doorway: _doorway,
                          tablePosition: _tablePosition,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          key: const Key('day1-furniture-models'),
                          painter: _FurniturePainter(
                            furniture: _furniture,
                            state: _houseDamageState,
                            bedsSprite: _bedsSprite,
                            wardrobesSprite: _wardrobesSprite,
                          ),
                        ),
                      ),
                    ),
                    for (final furniture in _furniture)
                      if (furniture.kind == _FurnitureKind.bed ||
                          furniture.kind == _FurnitureKind.wardrobe)
                        Positioned(
                          left:
                              furniture.position.dx - furniture.size.width / 2,
                          top:
                              furniture.position.dy - furniture.size.height / 2,
                          width: furniture.size.width,
                          height: furniture.size.height,
                          child: GestureDetector(
                            key: Key('day1-furniture-${furniture.id}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              final damaged =
                                  _houseDamageState ==
                                  _HouseDamageState.damaged;
                              _showMessage(
                                damaged
                                    ? '${furniture.kind == _FurnitureKind.bed ? "เตียง" : "ตู้เก็บของ"}พังชำรุด ไม่สามารถใช้งานได้'
                                    : furniture.kind == _FurnitureKind.bed
                                    ? 'เตียงนอนอยู่ในสภาพเรียบร้อย'
                                    : 'ตู้เก็บของพร้อมใช้งาน',
                              );
                            },
                          ),
                        ),
                    for (final object in _objects)
                      _buildWorldObject(object, isNight),
                    for (var index = 0; index < _debris.length; index++)
                      Positioned(
                        left: _debris[index].position.dx - 14,
                        top: _debris[index].position.dy - 14,
                        child: const _DebrisToken(),
                      ),
                    Positioned(
                      left: playerPosition.dx - 22,
                      top: playerPosition.dy - 22,
                      child: _PlayerToken(
                        key: const Key('day1-player'),
                        direction: _playerDirection,
                        motion: _isMoving
                            ? PlayerMotionState.run
                            : PlayerMotionState.idle,
                        elapsed: _spriteElapsed,
                        toolKind: _activeToolKind,
                        toolElapsed: _interactionSeconds,
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          key: const Key('day1-outside-house-darkness'),
                          painter: _OutsideHouseDimPainter(
                            house: _house,
                            opacity: _outsideDarkness,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorldObject(_WorldObject object, bool isNight) {
    final isCollected = _collectedObjects.contains(object.id);
    final isTable = object.kind == _ObjectKind.table;
    final canInteract = isTable || !isCollected;
    final active = _activeObjectId == object.id;
    return Positioned(
      left: object.position.dx - 50,
      top: object.position.dy - 50,
      child: GestureDetector(
        key: Key('day1-object-${object.id}'),
        behavior: HitTestBehavior.opaque,
        onTapDown: canInteract
            ? (_) {
                if (isNight && !isTable) return;
                _beginInteraction(object);
              }
            : null,
        onTapUp: (_) => _endInteraction(object.id),
        onTapCancel: () => _endInteraction(object.id),
        child: SizedBox(
          width: 100,
          height: 100,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _objectShape(object, isCollected, isNight),
                  const SizedBox(height: 2),
                  Text(
                    _objectLabel(object, isCollected),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      height: 1.1,
                      fontWeight: FontWeight.w900,
                      shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                    ),
                  ),
                ],
              ),
              if (active)
                SizedBox(
                  width: 72,
                  height: 72,
                  child: CircularProgressIndicator(
                    key: const Key('day1-interaction-progress'),
                    value: _interactionProgress,
                    strokeWidth: 5,
                    backgroundColor: Colors.white38,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD166)),
                  ),
                ),
              if (isTable && _tableReinforced)
                const Positioned(
                  right: 3,
                  top: 8,
                  child: Icon(
                    Icons.verified,
                    color: Color(0xFF9FE870),
                    size: 19,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _toolIconPath(_ObjectKind kind) => switch (kind) {
    _ObjectKind.tree => 'photo/sAxe.png',
    _ObjectKind.rock => 'photo/sPickAxe.png',
    _ObjectKind.table || _ObjectKind.radio => throw StateError(
      'Tool prompts are only available for resource objects.',
    ),
  };

  Widget _toolIcon(_ObjectKind kind) {
    if (kind == _ObjectKind.tree) {
      return SizedBox(
        key: const Key('day1-centered-axe-art'),
        width: 28,
        height: 28,
        child: ClipRect(
          child: Transform.translate(
            offset: const Offset(4, 0),
            child: Image.asset(
              _toolIconPath(kind),
              width: 56,
              height: 28,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.none,
            ),
          ),
        ),
      );
    }

    return Image.asset(
      _toolIconPath(kind),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none,
    );
  }

  Widget _objectShape(_WorldObject object, bool collected, bool isNight) {
    if (object.kind == _ObjectKind.tree) {
      final image = _treeSheetImage;
      if (image == null) {
        return SizedBox(
          key: Key('day1-tree-image-fallback-${object.id}'),
          width: 56,
          height: 76,
          child: Tooltip(
            message: _treeSheetError == null
                ? 'กำลังโหลดรูปต้นไม้'
                : 'โหลด $_treeAssetPath ไม่สำเร็จ: $_treeSheetError',
            child: const Icon(
              Icons.broken_image,
              color: Colors.white,
              size: 30,
            ),
          ),
        );
      }

      final rects = _treeSpriteRectsForImage(image);
      final index = _treeSpriteIndexByObjectId[object.id] ?? 0;
      final rect = rects[index];
      const displayHeight = 76.0;
      final displayWidth = displayHeight * rect.width / rect.height;
      return SizedBox(
        width: displayWidth,
        height: displayHeight,
        child: CustomPaint(
          key: Key('day1-tree-sprite-${object.id}'),
          painter: _SpriteCropPainter(
            image: image,
            sourceRect: rect,
            opacity: collected ? 0.62 : (isNight ? 0.78 : 1),
          ),
        ),
      );
    }

    if (object.kind == _ObjectKind.rock) {
      final image = _rockSheetImage;
      if (image == null) {
        return SizedBox(
          key: Key('day1-rock-image-fallback-${object.id}'),
          width: 64,
          height: 56,
          child: Tooltip(
            message: _rockSheetError == null
                ? 'กำลังโหลดรูปก้อนหิน'
                : 'โหลด $_rockAssetPath ไม่สำเร็จ: $_rockSheetError',
            child: const Icon(
              Icons.broken_image,
              color: Colors.white,
              size: 30,
            ),
          ),
        );
      }

      final rects = _rockSpriteRectsForImage(image);
      final index = _rockSpriteIndexByObjectId[object.id] ?? 0;
      return SizedBox(
        width: 64,
        height: 56,
        child: CustomPaint(
          key: Key('day1-rock-sprite-${object.id}'),
          painter: _SpriteCropPainter(
            image: image,
            sourceRect: rects[index],
            opacity: collected ? 0.62 : (isNight ? 0.78 : 1),
          ),
        ),
      );
    }

    final color = switch (object.kind) {
      _ObjectKind.tree =>
        collected ? const Color(0xFF53624A) : const Color(0xFF278448),
      _ObjectKind.rock =>
        collected ? const Color(0xFF646B6D) : const Color(0xFF929A9D),
      _ObjectKind.table =>
        _tableReinforced ? const Color(0xFF9B7139) : const Color(0xFF81552F),
      _ObjectKind.radio => const Color(0xFF4E6268),
    };
    final icon = switch (object.kind) {
      _ObjectKind.tree => Icons.park,
      _ObjectKind.rock => Icons.landscape,
      _ObjectKind.table => Icons.table_restaurant,
      _ObjectKind.radio => Icons.radio,
    };
    final enabled = !collected || object.kind == _ObjectKind.table;

    return Container(
      width: 46,
      height: 40,
      decoration: BoxDecoration(
        color: isNight ? Color.lerp(color, Colors.black, 0.28) : color,
        borderRadius: BorderRadius.circular(
          object.kind == _ObjectKind.tree ? 24 : 9,
        ),
        border: Border.all(
          color: enabled ? Colors.white70 : Colors.white24,
          width: 2,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(1, 3)),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 27),
    );
  }

  String _objectLabel(_WorldObject object, bool collected) {
    if (collected) return 'เก็บแล้ว';
    return switch (object.kind) {
      _ObjectKind.tree => 'ต้นไม้ · แตะค้าง',
      _ObjectKind.rock => 'ก้อนหิน · แตะค้าง',
      _ObjectKind.table =>
        _phase == _Phase.night
            ? 'โต๊ะ · แตะค้างเพื่อหลบ'
            : _tableReinforced
            ? 'จุดหลบภัยเสริมแรง'
            : 'โต๊ะอาหาร · แตะค้าง',
      _ObjectKind.radio => 'วิทยุ',
    };
  }

  void _updateSceneDrag(Offset currentPosition) {
    if (_sceneDragStart == null) return;
    final delta = currentPosition - _sceneDragStart!;
    if (delta.distance < 8) {
      _joystick = Offset.zero;
      return;
    }
    const maxDistance = 90.0;
    final limited = delta.distance > maxDistance
        ? delta / delta.distance * maxDistance
        : delta;
    _joystick = limited / maxDistance;
  }

  Widget _buildCircularJoystick() {
    return Positioned(
      left: 14,
      bottom: 14,
      child: Container(
        key: const Key('day1-virtual-joystick'),
        width: 152,
        height: 152,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xE018252A),
        ),
        child: VirtualJoystick(
          onDirectionChanged: (direction) {
            setState(() => _joystick = direction);
          },
        ),
      ),
    );
  }

  Widget _nightStatus() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _isShaking ? const Color(0xFF9A3834) : const Color(0xFF315D4A),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        _isShaking
            ? 'แผ่นดินไหว! ${_secondsLeft.ceil()} วิ'
            : 'ช่วงพัก · ${_secondsLeft.ceil()} วิ'
                  '${_isSheltering ? ' · หลบอยู่' : ''}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _movementOption({
    required Key key,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF315D4A) : const Color(0xFFE1E4DA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFFB9CB8A) : const Color(0xFFCDD3C5),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? Colors.white : const Color(0xFF4D5F53),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: selected ? Colors.white : const Color(0xFF26392E),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: selected
                          ? const Color(0xFFE8EDDE)
                          : const Color(0xFF718078),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBriefing() {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black54,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Material(
                color: const Color(0xFFF2F0E7),
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.radio, color: Color(0xFF9B3E36)),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'ประกาศเตือนภัยวันที่ 1',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'คืนนี้จะเกิดแผ่นดินไหวระดับปานกลาง '
                        'ให้รีบเก็บไม้และหินรอบบ้านเพื่อนำมาเสริมความแข็งแรง '
                        'ให้โต๊ะอาหารก่อนมืด',
                        style: TextStyle(height: 1.55),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'เลือกวิธีควบคุมการเดิน',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _movementOption(
                              key: const Key('day1-mode-click-drag'),
                              title: 'ลากในฉาก',
                              subtitle: 'กดและลากเมาส์',
                              icon: Icons.mouse_rounded,
                              selected:
                                  _movementMode == _MovementMode.sceneDrag,
                              onTap: () => setState(
                                () => _movementMode = _MovementMode.sceneDrag,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _movementOption(
                              key: const Key('day1-mode-circular-joystick'),
                              title: 'จอยสติ๊กกลม',
                              subtitle: 'ลาก 360°',
                              icon: Icons.control_camera_rounded,
                              selected:
                                  _movementMode ==
                                  _MovementMode.circularJoystick,
                              onTap: () => setState(
                                () => _movementMode =
                                    _MovementMode.circularJoystick,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: const Key('day1-acknowledge-button'),
                          onPressed: _acknowledgeRadio,
                          child: const Text('รับทราบ'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummary() {
    return _resultOverlay(
      title: 'จบวันที่ 1',
      message:
          'HP คงเหลือ $_hp%\nไม้ $_wood ชิ้น · หิน $_stone ก้อน\n'
          'ความเสียหาย: ${_windowBroken ? 'หน้าต่างบ้านแตก 1 บาน' : 'ไม่มี'}',
      buttonKey: const Key('day1-enter-day-two-button'),
      buttonLabel: 'เข้าสู่วันที่ 2',
      onPressed: () {
        widget.onEnterDayTwo?.call();
        Navigator.of(context).maybePop();
      },
    );
  }

  Widget _buildGameOver() {
    return _resultOverlay(
      title: 'Game Over',
      message: 'พลังชีวิตหมดลงระหว่างแผ่นดินไหว',
      buttonKey: const Key('day1-restart-button'),
      buttonLabel: 'เริ่มวันที่ 1 ใหม่',
      onPressed: _restartDay,
    );
  }

  Widget _resultOverlay({
    required String title,
    required String message,
    required Key buttonKey,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black87,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Material(
                color: const Color(0xFFF2F0E7),
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(message, style: const TextStyle(height: 1.5)),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: buttonKey,
                          onPressed: onPressed,
                          child: Text(buttonLabel),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// แผนที่พื้นหญ้า บ้าน ประตู และขอบเขตสีดำ
class _MapPainter extends CustomPainter {
  const _MapPainter({
    required this.house,
    required this.doorway,
    required this.tablePosition,
  });

  final Rect house;
  final Rect doorway;
  final Offset tablePosition;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFF6EAA62), BlendMode.src);

    final grassPaint = Paint()..color = const Color(0x3371CE6A);
    for (var y = 30.0; y < size.height; y += 86) {
      for (var x = 26.0 + (y % 2) * 18; x < size.width; x += 94) {
        canvas.drawCircle(Offset(x, y), 2.2, grassPaint);
      }
    }

    final road = Paint()..color = const Color(0xFFB7A678);
    canvas.drawRect(
      Rect.fromLTRB(
        doorway.left + doorway.width / 2 - 28,
        house.bottom,
        doorway.left + doorway.width / 2 + 28,
        size.height,
      ),
      road,
    );

    canvas.drawRect(house, Paint()..color = const Color(0xFFD8C99D));
    canvas.drawRect(
      Rect.fromLTWH(
        house.left + 18,
        house.top + 18,
        house.width - 36,
        house.height - 36,
      ),
      Paint()..color = const Color(0xFFE5D9B6),
    );

    final wall = Paint()
      ..color = const Color(0xFF4A3A2D)
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(house.left, house.top),
      Offset(house.right, house.top),
      wall,
    );
    canvas.drawLine(
      Offset(house.left, house.top),
      Offset(house.left, house.bottom),
      wall,
    );
    canvas.drawLine(
      Offset(house.right, house.top),
      Offset(house.right, house.bottom),
      wall,
    );
    canvas.drawLine(
      Offset(house.left, house.bottom),
      Offset(doorway.left, house.bottom),
      wall,
    );
    canvas.drawLine(
      Offset(doorway.right, house.bottom),
      Offset(house.right, house.bottom),
      wall,
    );

    final rug = Paint()..color = const Color(0xFF88A978);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: tablePosition, width: 150, height: 110),
        const Radius.circular(12),
      ),
      rug,
    );

    final border = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 34;
    canvas.drawRect(Offset.zero & size, border);
  }

  @override
  bool shouldRepaint(covariant _MapPainter oldDelegate) => false;
}

class _FurniturePainter extends CustomPainter {
  const _FurniturePainter({
    required this.furniture,
    required this.state,
    required this.bedsSprite,
    required this.wardrobesSprite,
  });

  final List<_FurnitureModel> furniture;
  final _HouseDamageState state;
  final ui.Image? bedsSprite;
  final ui.Image? wardrobesSprite;

  @override
  void paint(Canvas canvas, Size size) {
    for (final item in furniture) {
      final damaged = state == _HouseDamageState.damaged;
      final center = item.position;
      final rect = item.intactHitbox;

      switch (item.kind) {
        case _FurnitureKind.bed:
          if (!damaged && bedsSprite != null) {
            canvas.drawImageRect(
              bedsSprite!,
              _Day1ScreenState._bedSpriteRect,
              rect,
              Paint()
                ..filterQuality = FilterQuality.none
                ..isAntiAlias = false,
            );
            break;
          }
          canvas.save();
          if (damaged) canvas.rotate(-0.10);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(10)),
            Paint()
              ..color = damaged
                  ? const Color(0xFF9A765F)
                  : const Color(0xFFB8A48B),
          );
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(center.dx - rect.width * 0.08, center.dy),
              width: rect.width * 0.72,
              height: rect.height * 0.55,
            ),
            Paint()
              ..color = damaged
                  ? const Color(0xFF9A4D48)
                  : const Color(0xFFE8E1CF),
          );
          if (damaged) _drawCrack(canvas, center, rect.width * 0.28);
          canvas.restore();
          break;
        case _FurnitureKind.wardrobe:
          if (!damaged && wardrobesSprite != null) {
            canvas.drawImageRect(
              wardrobesSprite!,
              _Day1ScreenState._wardrobeSpriteRect,
              rect,
              Paint()
                ..filterQuality = FilterQuality.none
                ..isAntiAlias = false,
            );
            break;
          }
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(6)),
            Paint()
              ..color = damaged
                  ? const Color(0xFF75513B)
                  : const Color(0xFF7D5A3A),
          );
          canvas.drawLine(
            Offset(center.dx, rect.top + 8),
            Offset(center.dx, rect.bottom - 8),
            Paint()
              ..color = damaged
                  ? const Color(0xFFBE8B65)
                  : const Color(0xFFC29A6B)
              ..strokeWidth = 2,
          );
          if (damaged) _drawCrack(canvas, center, rect.width * 0.34);
          break;
        case _FurnitureKind.radioStand:
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(7)),
            Paint()
              ..color = damaged
                  ? const Color(0xFF786149)
                  : const Color(0xFFA07952),
          );
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(center.dx, center.dy - 4),
              width: rect.width * 0.62,
              height: rect.height * 0.44,
            ),
            Paint()
              ..color = damaged
                  ? const Color(0xFF4A4642)
                  : const Color(0xFF4E6268),
          );
          break;
        case _FurnitureKind.rug:
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(12)),
            Paint()
              ..color = damaged
                  ? const Color(0xFF68805E)
                  : const Color(0xFF88A978),
          );
          if (damaged) {
            canvas.drawLine(
              Offset(rect.left + 18, rect.bottom - 20),
              Offset(rect.right - 18, rect.top + 18),
              Paint()
                ..color = const Color(0xFF4C6248)
                ..strokeWidth = 4,
            );
          }
          break;
        case _FurnitureKind.plant:
          canvas.drawCircle(
            center,
            rect.width * (damaged ? 0.18 : 0.24),
            Paint()
              ..color = damaged
                  ? const Color(0xFF76594A)
                  : const Color(0xFFB98556),
          );
          canvas.drawCircle(
            Offset(center.dx, center.dy - (damaged ? 8 : 14)),
            rect.width * (damaged ? 0.15 : 0.22),
            Paint()
              ..color = damaged
                  ? const Color(0xFF5E7A50)
                  : const Color(0xFF568B50),
          );
          break;
        case _FurnitureKind.lamp:
          canvas.drawRect(
            Rect.fromCenter(
              center: center,
              width: rect.width * 0.22,
              height: rect.height,
            ),
            Paint()
              ..color = damaged
                  ? const Color(0xFF665A50)
                  : const Color(0xFF806B55),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(center.dx, center.dy - rect.height * 0.32),
                width: rect.width,
                height: rect.height * 0.42,
              ),
              const Radius.circular(8),
            ),
            Paint()
              ..color = damaged
                  ? const Color(0xFF73706A)
                  : const Color(0xFFD9C58A),
          );
          break;
      }
    }
  }

  void _drawCrack(Canvas canvas, Offset center, double radius) {
    final crack = Paint()
      ..color = const Color(0xFF4C2E28)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(center.dx - radius * 0.5, center.dy - radius * 0.25),
      Offset(center.dx, center.dy),
      crack,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + radius * 0.55, center.dy + radius * 0.35),
      crack,
    );
  }

  @override
  bool shouldRepaint(covariant _FurniturePainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.furniture != furniture ||
        oldDelegate.bedsSprite != bedsSprite ||
        oldDelegate.wardrobesSprite != wardrobesSprite;
  }
}

class _OutsideHouseDimPainter extends CustomPainter {
  const _OutsideHouseDimPainter({required this.house, required this.opacity});

  final Rect house;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;

    final outsideHousePath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(house);
    canvas.drawPath(
      outsideHousePath,
      Paint()
        ..style = PaintingStyle.fill
        ..color = Color.fromARGB((opacity * 255).round(), 8, 11, 18),
    );
  }

  @override
  bool shouldRepaint(covariant _OutsideHouseDimPainter oldDelegate) {
    return oldDelegate.house != house || oldDelegate.opacity != opacity;
  }
}

class _SpriteCropPainter extends CustomPainter {
  const _SpriteCropPainter({
    required this.image,
    required this.sourceRect,
    required this.opacity,
  });

  final ui.Image image;
  final Rect sourceRect;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = min(
      size.width / sourceRect.width,
      size.height / sourceRect.height,
    );
    final width = sourceRect.width * scale;
    final height = sourceRect.height * scale;
    final destination = Rect.fromLTWH(
      (size.width - width) / 2,
      (size.height - height) / 2,
      width,
      height,
    );
    canvas.drawImageRect(
      image,
      sourceRect,
      destination,
      Paint()
        ..filterQuality = FilterQuality.none
        ..color = Color.fromARGB((opacity * 255).round(), 255, 255, 255),
    );
  }

  @override
  bool shouldRepaint(covariant _SpriteCropPainter oldDelegate) =>
      image != oldDelegate.image ||
      sourceRect != oldDelegate.sourceRect ||
      opacity != oldDelegate.opacity;
}

/// ตัวละครวงกลมสีฟ้าที่มีขีดแสดงทิศทางการเดิน
class _PlayerToken extends StatelessWidget {
  const _PlayerToken({
    super.key,
    required this.direction,
    required this.motion,
    required this.elapsed,
    required this.toolKind,
    required this.toolElapsed,
  });

  final PlayerDirection8 direction;
  final PlayerMotionState motion;
  final double elapsed;
  final _ObjectKind? toolKind;
  final double toolElapsed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          PlayerSpriteSheet(
            direction: direction,
            motion: motion,
            elapsed: elapsed,
            size: 40,
          ),
          if (toolKind == _ObjectKind.tree || toolKind == _ObjectKind.rock)
            Positioned(
              left: -12,
              top: -19,
              child: _ToolSpriteSheet(
                kind: toolKind!,
                elapsed: toolElapsed,
                width: 68,
              ),
            ),
        ],
      ),
    );
  }
}

class _ToolSpriteSheet extends StatelessWidget {
  const _ToolSpriteSheet({
    required this.kind,
    required this.elapsed,
    required this.width,
  });

  static const int _columns = 7;

  final _ObjectKind kind;
  final double elapsed;
  final double width;

  @override
  Widget build(BuildContext context) {
    final assetPath = kind == _ObjectKind.tree
        ? 'photo/axeSwing.png'
        : 'photo/pickAxe.png';
    final frameWidth = kind == _ObjectKind.tree ? 68.0 : 71.0;
    final frameHeight = kind == _ObjectKind.tree ? 88.0 : 35.0;
    final rowCount = kind == _ObjectKind.tree ? 7 : 11;
    final frameCount = _columns * rowCount;
    final frame = (elapsed / 2 * frameCount).floor().clamp(0, frameCount - 1);
    final column = frame % _columns;
    final row = frame ~/ _columns;
    final scale = width / frameWidth;

    return SizedBox(
      key: Key('day1-tool-animation-${kind.name}'),
      width: width,
      height: frameHeight * scale,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment(
            -1 + column * 2 / (_columns - 1),
            -1 + row * 2 / (rowCount - 1),
          ),
          minWidth: frameWidth * _columns * scale,
          maxWidth: frameWidth * _columns * scale,
          minHeight: frameHeight * rowCount * scale,
          maxHeight: frameHeight * rowCount * scale,
          child: Image.asset(
            assetPath,
            key: ValueKey<int>(frame),
            width: frameWidth * _columns * scale,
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

class _DebrisToken extends StatelessWidget {
  const _DebrisToken();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: const Color(0xFFCAC3B4),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF615D56), width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 5, offset: Offset(2, 3)),
        ],
      ),
      child: const Icon(Icons.broken_image, size: 18, color: Color(0xFF5F5B55)),
    );
  }
}
