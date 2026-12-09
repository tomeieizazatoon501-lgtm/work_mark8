import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'fire_escape_stage.dart' show PersonPainter;

class FloodEscapeScreen extends StatefulWidget {
  const FloodEscapeScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<FloodEscapeScreen> createState() => _FloodEscapeScreenState();
}

class _FloodEscapeScreenState extends State<FloodEscapeScreen>
    with SingleTickerProviderStateMixin {
  static const List<double> _bridgeObstacleTimes = [2.4, 4.6, 6.8, 8.7];
  static const List<int> _bridgeObstacleLanes = [1, 0, 2, 1];
  static const Color _blue = Color(0xFF69C9DF);
  static const Color _green = Color(0xFF83D6A0);
  static const Color _amber = Color(0xFFFFBD52);
  static const Color _red = Color(0xFFFF6558);
  static const Color _panel = Color(0xFF242323);

  late final AnimationController _waterAnimation;
  late final FocusNode _focusNode;
  Timer? _gameTimer;
  Timer? _bridgeTimer;

  double _playerX = 0.10;
  double _waterLevel = 0.16;
  double _playerHeight = 0;
  int _money = 0;
  int _health = 3;
  int _bridgeLane = 1;
  int _bridgeJumpTicks = 0;
  int _nextBridgeObstacle = 0;
  double _bridgeElapsed = 0;
  bool _isClinging = false;
  bool _lifeJacketCollected = false;
  bool _isEnded = false;
  bool _hasWon = false;
  bool _isBridgeStage = false;
  String? _activeHazard;
  String _status = 'น้ำกำลังสูงขึ้น: เกาะกำแพงและปีนขึ้นที่สูง';
  Color _statusColor = _blue;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _waterAnimation = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _gameTimer = Timer.periodic(const Duration(milliseconds: 250), _tick);
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _bridgeTimer?.cancel();
    _waterAnimation.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;
    if (_isBridgeStage) {
      if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _moveBridgeLane(-1);
      } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _moveBridgeLane(1);
      } else if (event.logicalKey == LogicalKeyboardKey.space) {
        _jumpBridge();
      }
      return;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _move(-1);
    } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _move(1);
    } else if (event.logicalKey == LogicalKeyboardKey.keyC) {
      _toggleCling();
    } else if (event.logicalKey == LogicalKeyboardKey.space) {
      _climb();
    } else if (event.logicalKey == LogicalKeyboardKey.keyX) {
      _climbDown();
    } else if (event.logicalKey == LogicalKeyboardKey.keyE) {
      _interact();
    }
  }

  void _tick(Timer timer) {
    if (_isEnded) return;
    final nextWaterLevel = (_waterLevel + 0.0025).clamp(0.0, 0.78).toDouble();
    final sweptPosition =
        !_isClinging && !_lifeJacketCollected && _playerHeight < 0.2
        ? (_playerX - 0.002).clamp(0.04, 0.94).toDouble()
        : _playerX;
    if (nextWaterLevel == _waterLevel && sweptPosition == _playerX) return;
    setState(() {
      _waterLevel = nextWaterLevel;
      _playerX = sweptPosition;
    });

    _checkHazards();
  }

  void _move(double direction) {
    if (_isEnded) return;
    setState(() {
      _playerX = (_playerX + direction * (_isClinging ? 0.045 : 0.075))
          .clamp(0.04, 0.94)
          .toDouble();
    });
    _checkHazards();
    if (_activeHazard == null) {
      _showStatus(
        _isClinging
            ? 'เกาะกำแพงต้านกระแสน้ำ ค่อย ๆ เคลื่อนไปยังที่สูง'
            : 'กระแสน้ำเชี่ยว! กดเกาะกำแพงเพื่อไม่ให้ถูกพัด',
        color: _isClinging ? _green : _amber,
      );
    }
  }

  bool get _isNearWall =>
      (_playerX - 0.48).abs() < 0.10 || (_playerX - 0.82).abs() < 0.10;

  void _toggleCling() {
    if (_isEnded) return;
    if (!_isNearWall && !_isClinging) {
      _showStatus('เข้าใกล้กำแพงหรือเสาก่อนจึงจะเกาะได้');
      return;
    }
    setState(() {
      _isClinging = !_isClinging;
      _status = _isClinging
          ? 'เกาะกำแพงแล้ว กระแสน้ำพัดคุณไม่ได้'
          : 'ปล่อยมือจากกำแพง ระวังกระแสน้ำเชี่ยว';
      _statusColor = _isClinging ? _green : _amber;
    });
  }

  void _climb() {
    if (_isEnded) return;
    if (!_isNearWall) {
      _showStatus('ต้องอยู่ใกล้กำแพงหรือเสาเพื่อปีนขึ้น');
      return;
    }
    if (_playerHeight >= 0.72) {
      _showStatus('ขึ้นถึงที่สูงแล้ว มุ่งหน้าไปทางอพยพ', color: _green);
      return;
    }
    setState(() {
      _isClinging = true;
      _playerHeight = (_playerHeight + 0.24).clamp(0.0, 0.72).toDouble();
      _status = 'ปีนสูงขึ้นแล้ว อย่าลงไปในบริเวณน้ำท่วม';
      _statusColor = _green;
    });
    if (_playerHeight >= 0.72) _startBridgeStage();
  }

  void _startBridgeStage() {
    _gameTimer?.cancel();
    _waterAnimation.stop();
    setState(() {
      _isBridgeStage = true;
      _bridgeElapsed = 0;
      _bridgeLane = 1;
      _bridgeJumpTicks = 0;
      _nextBridgeObstacle = 0;
      _status = 'หลบสิ่งกีดขวางและปีนให้ถึงยอดภายใน 10 วินาที';
      _statusColor = _amber;
    });
    _bridgeTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      _tickBridge,
    );
  }

  void _tickBridge(Timer timer) {
    if (_isEnded) return;
    final nextElapsed = (_bridgeElapsed + 0.1).clamp(0.0, 10.0).toDouble();
    final isJumpingAtImpact = _bridgeJumpTicks > 0;
    var nextObstacle = _nextBridgeObstacle;
    var hitObstacle = false;

    while (nextObstacle < _bridgeObstacleTimes.length &&
        _bridgeElapsed < _bridgeObstacleTimes[nextObstacle] &&
        nextElapsed >= _bridgeObstacleTimes[nextObstacle]) {
      if (_bridgeLane == _bridgeObstacleLanes[nextObstacle] &&
          !isJumpingAtImpact) {
        hitObstacle = true;
      }
      nextObstacle++;
    }

    setState(() {
      _bridgeElapsed = nextElapsed;
      _bridgeJumpTicks = math.max(0, _bridgeJumpTicks - 1);
      _nextBridgeObstacle = nextObstacle;
    });
    if (hitObstacle) {
      _finish(false, 'ชนสิ่งกีดขวางบนสะพาน ลองเริ่มใหม่แล้วหลบให้ทัน');
      return;
    }
    if (nextElapsed >= 10) {
      setState(() => _money += 500);
      _finish(true, 'ปีนถึงยอดตึกทันเวลา ได้รับเงินรางวัล 500 ฿');
    }
  }

  void _moveBridgeLane(int direction) {
    if (_isEnded) return;
    final nextLane = (_bridgeLane + direction).clamp(0, 2).toInt();
    if (nextLane == _bridgeLane) return;
    setState(() {
      _bridgeLane = nextLane;
      _status = 'เปลี่ยนไปเลน ${_bridgeLane + 1} แล้ว ระวังเศษซากที่กำลังมา';
      _statusColor = _blue;
    });
  }

  void _jumpBridge() {
    if (_isEnded) return;
    setState(() {
      _bridgeJumpTicks = 12;
      _status = 'กระโดดหลบสิ่งกีดขวาง!';
      _statusColor = _green;
    });
  }

  void _climbDown() {
    if (_isEnded) return;
    if (_playerHeight <= 0) {
      _showStatus('คุณอยู่ระดับพื้นแล้ว');
      return;
    }
    if (!_isNearWall) {
      _showStatus('ต้องอยู่ใกล้กำแพงหรือเสาเพื่อปีนลง');
      return;
    }
    setState(() {
      _isClinging = true;
      _playerHeight = (_playerHeight - 0.24).clamp(0.0, 0.72).toDouble();
      _status = _playerHeight == 0
          ? 'ลงถึงพื้นแล้ว ระวังระดับน้ำ'
          : 'ปีนลงมาแล้ว เกาะกำแพงไว้ให้มั่น';
      _statusColor = _playerHeight == 0 ? _amber : _green;
    });
    _checkHazards();
  }

  void _checkHazards() {
    if (_isEnded) return;
    final playerElevation = 0.12 + _playerHeight * 1.08;
    final isUnderwater = playerElevation < _waterLevel;
    final hazard = isUnderwater && _playerX >= 0.62 && _playerX <= 0.72
        ? 'electric'
        : isUnderwater && _playerX >= 0.29 && _playerX <= 0.36
        ? 'drain'
        : null;

    if (hazard == null) {
      _activeHazard = null;
      return;
    }
    if (hazard == _activeHazard) return;

    _activeHazard = hazard;
    _health = (_health - 1).clamp(0, 3);
    final message = hazard == 'electric'
        ? 'โดนไฟฟ้าช็อต! รีบปีนขึ้นหรือถอยออกจากปลั๊ก'
        : 'ตกท่อใต้น้ำ! รีบออกจากจุดอันตราย';
    setState(() {
      _status = '$message แรงกายเหลือ $_health/3';
      _statusColor = _red;
    });
    if (_health == 0) {
      _finish(
        false,
        'บาดเจ็บเกินไปจาก${hazard == 'electric' ? 'ไฟฟ้ารั่ว' : 'ท่อใต้น้ำ'}',
      );
    }
  }

  void _interact() {
    if (_isEnded) return;
    if (!_lifeJacketCollected && (_playerX - 0.18).abs() < 0.08) {
      setState(() {
        _lifeJacketCollected = true;
        _money += 200;
        _status = 'เก็บเสื้อชูชีพแล้ว ช่วยต้านกระแสน้ำได้';
        _statusColor = _blue;
      });
      return;
    }
    if (_playerX >= 0.84) {
      if (_playerHeight < 0.60) {
        _showStatus('ทางอพยพอยู่ที่สูง ปีนขึ้นก่อนแล้วค่อยออก');
        return;
      }
      setState(() => _money += 1000);
      _finish(true, '');
      return;
    }
    _showStatus('ไม่มีสิ่งของใกล้ตัว ลองเก็บเสื้อชูชีพหรือปีนกำแพง');
  }

  void _showStatus(String message, {Color color = _amber}) {
    setState(() {
      _status = message;
      _statusColor = color;
    });
  }

  void _finish(bool won, String message) {
    _gameTimer?.cancel();
    _bridgeTimer?.cancel();
    setState(() {
      _isEnded = true;
      _hasWon = won;
      _status = won ? 'อพยพสำเร็จ!' : message;
      _statusColor = won ? _green : _red;
    });
  }

  void _restart() {
    _gameTimer?.cancel();
    _bridgeTimer?.cancel();
    setState(() {
      _playerX = 0.10;
      _waterLevel = 0.16;
      _playerHeight = 0;
      _money = 0;
      _health = 3;
      _isClinging = false;
      _lifeJacketCollected = false;
      _isEnded = false;
      _hasWon = false;
      _isBridgeStage = false;
      _bridgeElapsed = 0;
      _bridgeLane = 1;
      _bridgeJumpTicks = 0;
      _nextBridgeObstacle = 0;
      _activeHazard = null;
      _status = 'น้ำกำลังสูงขึ้น: เกาะกำแพงและปีนขึ้นที่สูง';
      _statusColor = _blue;
    });
    _waterAnimation.repeat();
    _gameTimer = Timer.periodic(const Duration(milliseconds: 250), _tick);
  }

  @override
  Widget build(BuildContext context) {
    if (_isBridgeStage) return _buildBridgeStage();
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final sceneHeight = (constraints.maxHeight * 0.38)
                  .clamp(230.0, 360.0)
                  .toDouble();
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: SizedBox(
                      width: constraints.maxWidth < 760
                          ? constraints.maxWidth
                          : 760,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildHeader(),
                            const SizedBox(height: 8),
                            _buildHud(),
                            const SizedBox(height: 8),
                            SizedBox(height: sceneHeight, child: _buildScene()),
                            const SizedBox(height: 8),
                            _buildControls(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: _panelDecoration,
      child: Row(
        children: [
          IconButton(
            tooltip: 'กลับหน้าเลือกด่าน',
            onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back),
          ),
          const Expanded(
            child: Text(
              'ด่าน 2: น้ำท่วม',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Text(
            'เงิน: $_money ฿',
            style: const TextStyle(
              color: _amber,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHud() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: _panelDecoration,
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.water, color: _blue),
              const SizedBox(width: 8),
              const Text('ระดับน้ำ'),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 12,
                    value: _waterLevel / 0.78,
                    color: _blue,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text('${(_waterLevel / 0.78 * 100).round()}%'),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text('สถานะ: ${_isClinging ? 'เกาะกำแพง' : 'ระวังกระแสน้ำ'}'),
              Text('เสื้อชูชีพ: ${_lifeJacketCollected ? '1' : '0'}'),
              Text('แรงกาย: $_health/3'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _status,
            textAlign: TextAlign.center,
            style: TextStyle(color: _statusColor, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildScene() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        return ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: FloodScenePainter(
                    waterLevel: _waterLevel,
                    phase: _waterAnimation.value,
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 0,
                right: 0,
                child: Text(
                  'ปีนขึ้นหลังคา แล้วเดินตามทางเชื่อมไปยังจุดอพยพ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
              ),
              Positioned(
                left: width * 0.60,
                bottom: 38 + height * _waterLevel,
                child: IgnorePointer(
                  child: _hazardTag(
                    label: 'ไฟดูด',
                    icon: Icons.electric_bolt,
                    color: _red,
                  ),
                ),
              ),
              Positioned(
                left: width * 0.25,
                bottom: 38 + height * _waterLevel,
                child: IgnorePointer(
                  child: _hazardTag(
                    label: 'ท่อดูด',
                    icon: Icons.warning_amber_rounded,
                    color: _amber,
                  ),
                ),
              ),
              if (!_lifeJacketCollected)
                Positioned(
                  left: width * 0.18,
                  bottom: 38 + height * _waterLevel + 50,
                  child: Container(
                    width: 50,
                    height: 46,
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF163A48),
                      border: Border.all(color: _amber, width: 2),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: const [
                        BoxShadow(color: Color(0x99000000), blurRadius: 6),
                      ],
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.health_and_safety,
                          color: Color(0xFF8FE5F3),
                          size: 24,
                        ),
                        Text(
                          'ชูชีพ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                left: width * _playerX,
                bottom: 28 + height * _playerHeight * 1.08,
                width: 42,
                height: 70,
                child: const CustomPaint(painter: PersonPainter()),
              ),
              if (_isEnded)
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xF210100F),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _hasWon ? 'อพยพสำเร็จ!' : 'ภารกิจล้มเหลว',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _hasWon ? _green : _red,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _hasWon
                                  ? 'หนีขึ้นที่สูงได้ทัน เงินรางวัลรวม $_money ฿'
                                  : _status,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              onPressed: _restart,
                              icon: const Icon(Icons.refresh),
                              label: const Text('เล่นอีกครั้ง'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _hazardTag({
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xE51A1715),
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 8),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBridgeStage() {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final sceneHeight = (constraints.maxHeight * 0.48)
                  .clamp(280.0, 440.0)
                  .toDouble();
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: SizedBox(
                      width: constraints.maxWidth < 760
                          ? constraints.maxWidth
                          : 760,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildBridgeHud(),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: sceneHeight,
                              child: _buildBridgeScene(),
                            ),
                            const SizedBox(height: 8),
                            _buildBridgeControls(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBridgeHud() {
    final secondsLeft = (10 - _bridgeElapsed).ceil().clamp(0, 10).toInt();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: _panelDecoration,
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'ฉากสะพานสูง',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '$secondsLeft วินาที',
                style: const TextStyle(
                  color: _amber,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: _bridgeElapsed / 10,
              color: _green,
              backgroundColor: Colors.white12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _status,
            textAlign: TextAlign.center,
            style: TextStyle(color: _statusColor, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'เลน ${_bridgeLane + 1} จาก 3 • กระโดดหลบสิ่งกีดขวาง',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildBridgeScene() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: BridgeClimbPainter(
                    elapsed: _bridgeElapsed,
                    obstacleTimes: _bridgeObstacleTimes,
                    obstacleLanes: _bridgeObstacleLanes,
                  ),
                ),
              ),
              const Positioned(
                top: 12,
                left: 0,
                right: 0,
                child: Text(
                  'สะพานลอยฟ้า • หลบเศษซากให้ถึงยอดตึก',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: Colors.black, blurRadius: 5)],
                  ),
                ),
              ),
              Positioned(
                left: width * (0.22 + _bridgeLane * 0.28) - 21,
                bottom: 24 + (_bridgeJumpTicks > 0 ? 48 : 0),
                width: 42,
                height: 70,
                child: const CustomPaint(painter: PersonPainter()),
              ),
              if (_isEnded)
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xF210100F),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _hasWon ? 'ถึงยอดตึกแล้ว!' : 'พลาดบนสะพาน!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _hasWon ? _green : _red,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _hasWon
                                  ? 'ปีนถึงยอดตึกใน 10 วินาที รับรางวัล 500 ฿'
                                  : _status,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              onPressed: _restart,
                              icon: const Icon(Icons.refresh),
                              label: const Text('เล่นใหม่'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBridgeControls() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: _panelDecoration,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: () => _moveBridgeLane(-1),
            icon: const Icon(Icons.arrow_back),
            label: const Text('เลนซ้าย'),
            key: const ValueKey('bridge-left'),
          ),
          FilledButton.icon(
            onPressed: _jumpBridge,
            icon: const Icon(Icons.vertical_align_top),
            label: const Text('กระโดด'),
            key: const ValueKey('bridge-jump'),
          ),
          OutlinedButton.icon(
            onPressed: () => _moveBridgeLane(1),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('เลนขวา'),
            key: const ValueKey('bridge-right'),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: _panelDecoration,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _moveButton(Icons.arrow_back, -1, 'เดินซ้าย'),
              _moveButton(Icons.arrow_forward, 1, 'เดินขวา'),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _toggleCling,
                icon: Icon(_isClinging ? Icons.pan_tool : Icons.back_hand),
                label: Text(_isClinging ? 'ปล่อยกำแพง' : 'เกาะกำแพง'),
              ),
              OutlinedButton.icon(
                onPressed: _climb,
                icon: const Icon(Icons.height),
                label: const Text('ปีนขึ้น'),
              ),
              OutlinedButton.icon(
                onPressed: _climbDown,
                icon: const Icon(Icons.vertical_align_bottom),
                label: const Text('ปีนลง'),
              ),
              FilledButton.icon(
                onPressed: _interact,
                icon: const Icon(Icons.touch_app),
                label: const Text('เก็บ / อพยพ'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _moveButton(IconData icon, double direction, String label) {
    return SizedBox(
      width: 58,
      height: 48,
      child: IconButton.filledTonal(
        onPressed: () => _move(direction),
        tooltip: label,
        icon: Icon(icon),
      ),
    );
  }

  BoxDecoration get _panelDecoration => BoxDecoration(
    color: _panel,
    border: Border.all(color: const Color(0xFF49423D)),
    borderRadius: BorderRadius.circular(6),
  );
}

class BridgeClimbPainter extends CustomPainter {
  const BridgeClimbPainter({
    required this.elapsed,
    required this.obstacleTimes,
    required this.obstacleLanes,
  });

  final double elapsed;
  final List<double> obstacleTimes;
  final List<int> obstacleLanes;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF243E68), Color(0xFF7185A4), Color(0xFFE9A66C)],
        ).createShader(bounds),
    );

    final skylinePaint = Paint()..color = const Color(0xFF293143);
    final windowPaint = Paint()..color = const Color(0xFFFFD98A);
    final buildings = <Rect>[
      Rect.fromLTWH(
        size.width * 0.02,
        size.height * 0.32,
        size.width * 0.13,
        size.height * 0.68,
      ),
      Rect.fromLTWH(
        size.width * 0.15,
        size.height * 0.18,
        size.width * 0.13,
        size.height * 0.82,
      ),
      Rect.fromLTWH(
        size.width * 0.75,
        size.height * 0.25,
        size.width * 0.12,
        size.height * 0.75,
      ),
      Rect.fromLTWH(
        size.width * 0.87,
        size.height * 0.10,
        size.width * 0.13,
        size.height * 0.90,
      ),
    ];
    for (final building in buildings) {
      canvas.drawRect(building, skylinePaint);
      for (var row = 0; row < 6; row++) {
        for (var column = 0; column < 2; column++) {
          final window = Rect.fromLTWH(
            building.left + 7 + column * 15,
            building.top + 10 + row * 22,
            7,
            10,
          );
          if (window.right < building.right &&
              window.bottom < building.bottom) {
            canvas.drawRect(window, windowPaint);
          }
        }
      }
    }

    final road = Path()
      ..moveTo(size.width * 0.42, size.height * 0.12)
      ..lineTo(size.width * 0.58, size.height * 0.12)
      ..lineTo(size.width * 0.96, size.height)
      ..lineTo(size.width * 0.04, size.height)
      ..close();
    canvas.drawPath(road, Paint()..color = const Color(0xFF34343A));
    canvas.drawPath(
      road,
      Paint()
        ..color = const Color(0xFFB7A58B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    final railPaint = Paint()
      ..color = const Color(0xFFD8C39C)
      ..strokeWidth = 3;
    for (final side in [-1.0, 1.0]) {
      final rail = Path()
        ..moveTo(size.width * (0.5 + side * 0.09), size.height * 0.12)
        ..lineTo(size.width * (0.5 + side * 0.46), size.height);
      canvas.drawPath(rail, railPaint);
      for (var index = 1; index <= 6; index++) {
        final progress = index / 7;
        final y = size.height * (0.12 + progress * 0.82);
        final halfWidth = 0.09 + progress * 0.37;
        canvas.drawLine(
          Offset(size.width * (0.5 + side * halfWidth), y),
          Offset(size.width * (0.5 + side * (halfWidth - 0.045)), y),
          railPaint,
        );
      }
    }

    final lanePaint = Paint()
      ..color = const Color(0x99E9DAB5)
      ..strokeWidth = 2;
    for (final laneOffset in [-1.0, 1.0]) {
      for (var index = 0; index < 7; index++) {
        final progress = index / 7;
        final nextProgress = progress + 0.045;
        final topY = size.height * (0.12 + progress * 0.82);
        final bottomY = size.height * (0.12 + nextProgress * 0.82);
        final topHalfWidth = 0.09 + progress * 0.37;
        final bottomHalfWidth = 0.09 + nextProgress * 0.37;
        canvas.drawLine(
          Offset(size.width * (0.5 + laneOffset * topHalfWidth / 3), topY),
          Offset(
            size.width * (0.5 + laneOffset * bottomHalfWidth / 3),
            bottomY,
          ),
          lanePaint,
        );
      }
    }

    for (var index = 0; index < obstacleTimes.length; index++) {
      final startTime = obstacleTimes[index] - 1.6;
      if (elapsed < startTime || elapsed > obstacleTimes[index]) continue;
      final progress = ((elapsed - startTime) / 1.6).clamp(0.0, 1.0).toDouble();
      final y = size.height * (0.12 + progress * 0.64);
      final halfRoadWidth = 0.09 + (y / size.height) * 0.37;
      final laneCenter =
          size.width *
          (0.5 + (obstacleLanes[index] - 1) * halfRoadWidth * 0.66);
      final blockWidth = size.width * (0.055 + progress * 0.10);
      final blockHeight = 10 + progress * 19;
      final obstacleRect = Rect.fromCenter(
        center: Offset(laneCenter, y),
        width: blockWidth,
        height: blockHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(obstacleRect, const Radius.circular(3)),
        Paint()..color = const Color(0xFFB64E37),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(obstacleRect, const Radius.circular(3)),
        Paint()
          ..color = const Color(0xFFFFC45B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      for (var stripe = -1; stripe <= 1; stripe++) {
        final stripeX = laneCenter + stripe * blockWidth * 0.25;
        canvas.drawLine(
          Offset(stripeX, y - blockHeight * 0.3),
          Offset(stripeX + 4, y + blockHeight * 0.3),
          Paint()
            ..color = const Color(0xFFFFE6A4)
            ..strokeWidth = 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant BridgeClimbPainter oldDelegate) =>
      oldDelegate.elapsed != elapsed ||
      oldDelegate.obstacleTimes != obstacleTimes ||
      oldDelegate.obstacleLanes != obstacleLanes;
}

class FloodScenePainter extends CustomPainter {
  const FloodScenePainter({required this.waterLevel, required this.phase});

  final double waterLevel;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF536B79), Color(0xFF354D59), Color(0xFF263940)],
        ).createShader(Offset.zero & size),
    );

    final buildingPaint = Paint()..color = const Color(0xFF877A68);
    final windowPaint = Paint()..color = const Color(0xFFB7DCE2);
    final roofPaint = Paint()..color = const Color(0xFFB29372);
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.42,
        size.height * 0.06,
        size.width * 0.49,
        size.height * 0.94,
      ),
      buildingPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.42,
        size.height * 0.045,
        size.width * 0.49,
        size.height * 0.025,
      ),
      roofPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.42, size.height * 0.02),
      Offset(size.width * 0.91, size.height * 0.02),
      Paint()
        ..color = const Color(0xFFB29372)
        ..strokeWidth = 3,
    );
    for (final x in [0.45, 0.54, 0.63, 0.72, 0.81, 0.86]) {
      for (final y in [0.12, 0.26, 0.40, 0.54]) {
        canvas.drawRect(
          Rect.fromLTWH(size.width * x, size.height * y, 16, 14),
          windowPaint,
        );
      }
    }

    final ladderPaint = Paint()
      ..color = const Color(0xFFD1B58E)
      ..strokeWidth = 2;
    for (final x in [0.48, 0.82]) {
      for (final offset in [-0.012, 0.012]) {
        canvas.drawLine(
          Offset(size.width * (x + offset), size.height * 0.10),
          Offset(size.width * (x + offset), size.height * 0.62),
          ladderPaint,
        );
      }
      for (var y = 0.14; y <= 0.60; y += 0.06) {
        canvas.drawLine(
          Offset(size.width * (x - 0.012), size.height * y),
          Offset(size.width * (x + 0.012), size.height * y),
          ladderPaint,
        );
      }
    }

    final waterTop = size.height * (1 - waterLevel);
    final waterPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xA969C9DF), Color(0xE83583A0)],
      ).createShader(Rect.fromLTWH(0, waterTop, size.width, size.height));
    final wave = Path()..moveTo(0, waterTop);
    for (var x = 0.0; x <= size.width; x += 8) {
      wave.lineTo(
        x,
        waterTop +
            math.sin((x / size.width * math.pi * 4) + phase * math.pi * 2) * 4,
      );
    }
    wave
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(wave, waterPaint);

    _drawFloatingDebris(canvas, size, waterTop);
    _drawExposedWire(canvas, size, waterTop);
    _drawDrain(canvas, size, waterTop);

    final exit = Paint()..color = const Color(0xFF83D6A0);
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.82,
        size.height * 0.045,
        size.width * 0.06,
        size.height * 0.035,
      ),
      exit,
    );
  }

  void _drawFloatingDebris(Canvas canvas, Size size, double waterTop) {
    final drift = math.sin(phase * math.pi * 2);
    final bob = math.cos(phase * math.pi * 2);

    final bottleCenter = Offset(
      size.width * 0.12 + drift * 7,
      waterTop + 10 + bob * 2,
    );
    canvas.save();
    canvas.translate(bottleCenter.dx, bottleCenter.dy);
    canvas.rotate(-0.15 + drift * 0.05);
    final bottlePaint = Paint()..color = const Color(0xCC9AC8B2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-17, -6, 25, 12),
        const Radius.circular(5),
      ),
      bottlePaint,
    );
    canvas.drawRect(
      const Rect.fromLTWH(7, -3, 5, 6),
      Paint()..color = const Color(0xFFD4D7B5),
    );
    canvas.drawRect(
      const Rect.fromLTWH(11, -3, 4, 6),
      Paint()..color = const Color(0xFFB05D43),
    );
    canvas.drawLine(
      const Offset(-12, -2),
      const Offset(2, -2),
      Paint()
        ..color = const Color(0x99FFFFFF)
        ..strokeWidth = 1.5,
    );
    canvas.restore();

    final plankCenter = Offset(
      size.width * 0.51 - drift * 9,
      waterTop + 17 + bob * 2.5,
    );
    canvas.save();
    canvas.translate(plankCenter.dx, plankCenter.dy);
    canvas.rotate(0.10 + bob * 0.04);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-27, -5, 54, 10),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF684B35),
    );
    final woodGrain = Paint()
      ..color = const Color(0xFFB18A5B)
      ..strokeWidth = 1.4;
    canvas.drawLine(const Offset(-19, -1), const Offset(5, -1), woodGrain);
    canvas.drawLine(const Offset(10, 3), const Offset(22, 3), woodGrain);
    canvas.restore();

    final bagCenter = Offset(
      size.width * 0.92 + drift * 5,
      waterTop + 12 - bob * 2,
    );
    final bag = Path()
      ..moveTo(bagCenter.dx - 15, bagCenter.dy - 3)
      ..lineTo(bagCenter.dx - 9, bagCenter.dy - 10)
      ..lineTo(bagCenter.dx - 2, bagCenter.dy - 6)
      ..lineTo(bagCenter.dx + 5, bagCenter.dy - 11)
      ..lineTo(bagCenter.dx + 15, bagCenter.dy - 2)
      ..lineTo(bagCenter.dx + 10, bagCenter.dy + 8)
      ..lineTo(bagCenter.dx - 7, bagCenter.dy + 7)
      ..close();
    canvas.drawPath(
      bag,
      Paint()
        ..color = const Color(0xCCB7C7C4)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      bag,
      Paint()
        ..color = const Color(0xFF64777A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawLine(
      Offset(bagCenter.dx - 4, bagCenter.dy - 5),
      Offset(bagCenter.dx + 5, bagCenter.dy + 4),
      Paint()
        ..color = const Color(0x99FFFFFF)
        ..strokeWidth = 1.5,
    );
  }

  void _drawExposedWire(Canvas canvas, Size size, double waterTop) {
    final x = size.width * 0.67;
    final wireEndY = (waterTop - 5).clamp(
      size.height * 0.18,
      size.height * 0.88,
    );
    final cable = Path()
      ..moveTo(x - 5, size.height * 0.19)
      ..cubicTo(
        x + 24,
        size.height * 0.27,
        x - 18,
        wireEndY - 38,
        x + 2,
        wireEndY,
      );
    canvas.drawPath(
      cable,
      Paint()
        ..color = const Color(0xFF090B0E)
        ..strokeWidth = 8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      cable,
      Paint()
        ..color = const Color(0xFF665A4F)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    final wireTip = Offset(x + 2, wireEndY);
    canvas.drawLine(
      wireTip,
      wireTip + const Offset(-4, 9),
      Paint()
        ..color = const Color(0xFFFF8B36)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      wireTip,
      wireTip + const Offset(4, 8),
      Paint()
        ..color = const Color(0xFFFFD75E)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    final sparkCenter = Offset(x, waterTop);
    final glow = Paint()
      ..color = const Color(0x8869E8FF)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13);
    canvas.drawCircle(
      sparkCenter,
      27 + math.sin(phase * math.pi * 2) * 3,
      glow,
    );
    final spark = Paint()
      ..color = phase < 0.5 ? Colors.white : const Color(0xFF8BF3FF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final side in [-1.0, 1.0]) {
      final arc = Path()
        ..moveTo(x + side * 4, waterTop - 18)
        ..lineTo(x + side * 13, waterTop - 9)
        ..lineTo(x + side * 5, waterTop - 3)
        ..lineTo(x + side * 22, waterTop + 3);
      canvas.drawPath(arc, spark);
    }

    _drawWarningTriangle(
      canvas,
      Offset(x + 31, size.height * 0.36),
      const Color(0xFFFF6558),
    );
  }

  void _drawDrain(Canvas canvas, Size size, double waterTop) {
    final center = Offset(size.width * 0.33, waterTop + 3);
    final outerRect = Rect.fromCenter(center: center, width: 70, height: 28);
    canvas.drawOval(outerRect, Paint()..color = const Color(0xFFB7C4C9));
    canvas.drawOval(
      outerRect.deflate(5),
      Paint()..color = const Color(0xFF273139),
    );
    final holeRect = outerRect.deflate(11);
    canvas.drawOval(holeRect, Paint()..color = const Color(0xFF05090D));

    final swirlPaint = Paint()
      ..color = const Color(0xFF91F0FF)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (var index = 0; index < 3; index++) {
      final rect = Rect.fromCenter(
        center: center,
        width: 30.0 + index * 12,
        height: 9.0 + index * 5,
      );
      canvas.drawArc(
        rect,
        phase * math.pi * 2 + index * 1.6,
        math.pi * 1.35,
        false,
        swirlPaint,
      );
    }

    final gratePaint = Paint()
      ..color = const Color(0xFFFFC45B)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - 22, center.dy - 2),
      Offset(center.dx + 22, center.dy - 2),
      gratePaint,
    );
    canvas.drawLine(
      Offset(center.dx - 20, center.dy + 5),
      Offset(center.dx + 20, center.dy + 5),
      gratePaint,
    );

    _drawWarningTriangle(
      canvas,
      Offset(center.dx, center.dy - 31),
      const Color(0xFFFFC45B),
    );
  }

  void _drawWarningTriangle(Canvas canvas, Offset center, Color color) {
    final triangle = Path()
      ..moveTo(center.dx, center.dy - 17)
      ..lineTo(center.dx + 19, center.dy + 15)
      ..lineTo(center.dx - 19, center.dy + 15)
      ..close();
    canvas.drawPath(triangle, Paint()..color = const Color(0xFF17191B));
    canvas.drawPath(
      triangle,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final exclamationPaint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, center.dy - 7),
      Offset(center.dx, center.dy + 4),
      exclamationPaint,
    );
    canvas.drawCircle(
      Offset(center.dx, center.dy + 10),
      1.8,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant FloodScenePainter oldDelegate) =>
      oldDelegate.waterLevel != waterLevel || oldDelegate.phase != phase;
}
