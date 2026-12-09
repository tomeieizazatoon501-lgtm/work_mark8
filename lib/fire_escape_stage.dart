import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const FireEscapeApp());
}

class FireEscapeApp extends StatelessWidget {
  const FireEscapeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ทางรอด: เพลิงไหม้',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFBD52),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF171717),
        fontFamily: 'Leelawadee UI',
        useMaterial3: true,
      ),
      home: const FireEscapeScreen(),
    );
  }
}

class FireEscapeScreen extends StatefulWidget {
  const FireEscapeScreen({super.key, this.onExitReached});

  final VoidCallback? onExitReached;

  @override
  State<FireEscapeScreen> createState() => _FireEscapeScreenState();
}

class _FireEscapeScreenState extends State<FireEscapeScreen>
    with SingleTickerProviderStateMixin {
  static const Color _amber = Color(0xFFFFBD52);
  static const Color _green = Color(0xFF83D6A0);
  static const Color _red = Color(0xFFFF6558);
  static const Color _panel = Color(0xFF242323);

  late final AnimationController _ambientAnimation;
  Timer? _gameTimer;
  Timer? _transitionTimer;

  double _playerX = 0.10;
  double _oxygen = 100;
  int _money = 0;
  int _medkits = 0;
  bool _isCrouching = false;
  bool _medkitCollected = false;
  bool _rescued = false;
  bool _doorAChecked = false;
  bool _exitChecked = false;
  bool _isEnded = false;
  bool _hasWon = false;
  String _status = 'ควันสะสมด้านบน: คลานต่ำและตรวจประตูก่อนเปิด';
  Color _statusColor = _amber;

  @override
  void initState() {
    super.initState();
    _ambientAnimation = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
    _gameTimer = Timer.periodic(const Duration(milliseconds: 250), _tick);
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _transitionTimer?.cancel();
    _ambientAnimation.dispose();
    super.dispose();
  }

  void _tick(Timer timer) {
    if (_isEnded) return;

    final touchingSmoke = !_isCrouching;
    final oxygenChangePerSecond = touchingSmoke ? -1.5 : 4.0;
    final nextOxygen = (_oxygen + oxygenChangePerSecond * 0.25)
        .clamp(0.0, 100.0)
        .toDouble();

    if (nextOxygen == _oxygen) return;
    setState(() => _oxygen = nextOxygen);
    if (_oxygen <= 0) {
      _finish(false, 'สูดควันมากเกินไป คลานต่ำเพื่อหลบควันและฟื้นออกซิเจน');
    }
  }

  void _move(double amount) {
    if (_isEnded) return;
    setState(() {
      final speed = _isCrouching ? 0.0455 : 0.07;
      _playerX = (_playerX + amount.sign * speed).clamp(0.04, 0.88).toDouble();
    });
  }

  void _toggleCrouch() {
    if (_isEnded) return;
    setState(() {
      _isCrouching = !_isCrouching;
      _status = _isCrouching ? 'คลานต่ำเพื่อหลบควัน' : 'กำลังยืน ระวังควันพิษ';
      _statusColor = _isCrouching ? _green : _amber;
    });
  }

  void _checkDoor() {
    if (_isEnded) return;
    if ((_playerX - 0.48).abs() < 0.08) {
      setState(() {
        _doorAChecked = true;
        _status = 'ประตู A ร้อน ห้ามเปิด ให้หาทางออกอื่น';
        _statusColor = _red;
      });
      return;
    }
    if ((_playerX - 0.84).abs() < 0.08) {
      setState(() {
        _exitChecked = true;
        _status = 'ทางหนีไฟเย็น สามารถใช้เป็นทางออกได้';
        _statusColor = _green;
      });
      return;
    }
    setState(() {
      _status = 'เข้าไปใกล้ประตูก่อนจึงจะตรวจได้';
      _statusColor = Colors.white70;
    });
  }

  void _interact() {
    if (_isEnded) return;

    if (!_medkitCollected && (_playerX - 0.27).abs() < 0.07) {
      setState(() {
        _medkitCollected = true;
        _medkits = 1;
        _money += 200;
        _status = 'เก็บชุดปฐมพยาบาลแล้ว ใช้ช่วยผู้ติดค้างได้';
        _statusColor = _amber;
      });
      return;
    }

    if (!_rescued && (_playerX - 0.67).abs() < 0.08) {
      if (_medkits == 0) {
        setState(() {
          _status = 'ผู้ติดค้างบาดเจ็บ ต้องหาชุดปฐมพยาบาลก่อน';
          _statusColor = _amber;
        });
        return;
      }
      setState(() {
        _medkits -= 1;
        _rescued = true;
        _money += 500;
        _status = 'ช่วยผู้ติดค้างสำเร็จ พาไปทางหนีไฟ';
        _statusColor = _green;
      });
      return;
    }

    if ((_playerX - 0.48).abs() < 0.08) {
      if (!_doorAChecked) {
        _showStatus('ต้องตรวจความร้อนของประตูก่อน ห้ามเปิดทันที');
      } else {
        _finish(false, 'ประตูร้อน มีไฟอยู่ด้านหลัง อย่าเปิด ให้ใช้ทางหนีไฟ');
      }
      return;
    }

    if ((_playerX - 0.84).abs() < 0.08) {
      if (!_exitChecked) {
        _showStatus('ต้องตรวจความร้อนของประตูก่อน ห้ามเปิดทันที');
      } else {
        setState(() => _money += 1000);
        _finish(true, '');
      }
      return;
    }

    _showStatus('ไม่มีสิ่งของหรือประตูอยู่ใกล้', color: Colors.white70);
  }

  void _showStatus(String message, {Color color = _amber}) {
    setState(() {
      _status = message;
      _statusColor = color;
    });
  }

  void _finish(bool won, String message) {
    setState(() {
      _isEnded = true;
      _hasWon = won;
      _status = won ? 'รอดชีวิตสำเร็จ!' : message;
      _statusColor = won ? _green : _red;
    });
    if (won) {
      _transitionTimer?.cancel();
      _transitionTimer = Timer(const Duration(seconds: 1), () {
        widget.onExitReached?.call();
      });
    }
  }

  void _restart() {
    setState(() {
      _playerX = 0.10;
      _oxygen = 100;
      _money = 0;
      _medkits = 0;
      _isCrouching = false;
      _medkitCollected = false;
      _rescued = false;
      _doorAChecked = false;
      _exitChecked = false;
      _isEnded = false;
      _hasWon = false;
      _status = 'ควันสะสมด้านบน: คลานต่ำและตรวจประตูก่อนเปิด';
      _statusColor = _amber;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                        : 760.0,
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
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: _panelDecoration,
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'ด่าน 2: หนีไฟ',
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
              const Icon(Icons.air, color: Color(0xFF69C9DF)),
              const SizedBox(width: 8),
              const Text('ออกซิเจน'),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 12,
                    value: _oxygen / 100,
                    color: _oxygen > 30 ? const Color(0xFF69C9DF) : _red,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text('${_oxygen.ceil()}%'),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text.rich(
                TextSpan(
                  text: 'ภารกิจเสริม: ',
                  children: [
                    TextSpan(
                      text: _rescued ? 'ช่วยสำเร็จ' : 'ช่วยคนติดค้าง',
                      style: const TextStyle(
                        color: _amber,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Text('ชุดปฐมพยาบาล: $_medkits'),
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
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF393532),
                  Color(0xFF514337),
                  Color(0xFF4B3428),
                ],
                stops: [0, 0.66, 1],
              ),
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: height - 83,
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _ambientAnimation,
                      builder: (context, child) => CustomPaint(
                        painter: SmokePainter(_ambientAnimation.value),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 0,
                  right: 0,
                  child: Text(
                    'ควันพิษสะสมด้านบน',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 12,
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  bottom: 28,
                  width: width * 0.08,
                  height: height * 0.48,
                  child: IgnorePointer(child: _animatedFire()),
                ),
                Positioned(
                  right: 0,
                  bottom: 28,
                  width: width * 0.08,
                  height: height * 0.48,
                  child: IgnorePointer(child: _animatedFire()),
                ),
                _buildDoor(
                  left: width * 0.48 - 30,
                  bottom: 28,
                  label: 'ประตู A',
                  checked: _doorAChecked,
                  hot: true,
                  height: height * 0.40,
                ),
                _buildDoor(
                  left: width * 0.84 - 30,
                  bottom: 28,
                  label: 'ทางหนีไฟ',
                  checked: _exitChecked,
                  hot: false,
                  height: height * 0.40,
                ),
                if (!_medkitCollected)
                  Positioned(
                    left: width * 0.27,
                    bottom: 38,
                    child: Container(
                      width: 32,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3EAD6),
                        border: Border.all(
                          color: const Color(0xFFFFF0C9),
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Color(0xFFBD4539),
                        size: 23,
                      ),
                    ),
                  ),
                if (!_rescued) ...[
                  Positioned(
                    left: width * 0.64,
                    bottom: 34,
                    child: Transform.rotate(
                      angle: -0.3,
                      child: Container(
                        width: 52,
                        height: 11,
                        decoration: BoxDecoration(
                          color: const Color(0xFF5B4632),
                          border: Border.all(color: const Color(0xFF916B42)),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.67,
                    bottom: 28,
                    width: 50,
                    height: 70,
                    child: const CustomPaint(
                      painter: PersonPainter(isVictim: true, isCrouching: true),
                    ),
                  ),
                ],
                Positioned(
                  left: width * _playerX,
                  bottom: 28,
                  width: _isCrouching ? 50 : 42,
                  height: _isCrouching ? 40 : 70,
                  child: CustomPaint(
                    painter: PersonPainter(isCrouching: _isCrouching),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 28,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFF422B20),
                      border: Border(
                        top: BorderSide(color: Color(0xFF826044), width: 3),
                      ),
                    ),
                  ),
                ),
                if (_isEnded) _buildResultOverlay(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _animatedFire() {
    return AnimatedBuilder(
      animation: _ambientAnimation,
      builder: (context, child) => CustomPaint(
        painter: FlamePainter(_ambientAnimation.value),
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _buildDoor({
    required double left,
    required double bottom,
    required String label,
    required bool checked,
    required bool hot,
    required double height,
  }) {
    final color = checked
        ? hot
              ? const Color(0xFF8D3026)
              : const Color(0xFF285D56)
        : const Color(0xFF75513C);
    return Positioned(
      left: left,
      bottom: bottom,
      width: 60,
      height: height,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(
            color: checked
                ? hot
                      ? const Color(0xFFFF8068)
                      : const Color(0xFF76CFC0)
                : const Color(0xFFB29372),
            width: 3,
          ),
          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 4)],
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildResultOverlay() {
    final resultText = _hasWon
        ? 'ออกจากอาคารได้แล้ว เงินรางวัลรวม $_money ฿\n'
              '${_rescued ? 'ภารกิจเสริม: ช่วยคนสำเร็จ' : 'ภารกิจเสริม: ยังช่วยคนไม่สำเร็จ'}'
        : _status;
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xF210100F),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _hasWon ? 'รอดชีวิตสำเร็จ!' : 'ภารกิจล้มเหลว',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _hasWon ? _green : _red,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(resultText, textAlign: TextAlign.center),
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
                onPressed: _toggleCrouch,
                icon: Icon(
                  _isCrouching
                      ? Icons.accessibility_new
                      : Icons.airline_seat_legroom_reduced,
                ),
                label: Text(_isCrouching ? 'ลุกขึ้น' : 'คลานต่ำ'),
              ),
              OutlinedButton.icon(
                onPressed: _checkDoor,
                icon: const Icon(Icons.back_hand_outlined),
                label: const Text('ตรวจประตู'),
              ),
              FilledButton.icon(
                onPressed: _interact,
                icon: const Icon(Icons.touch_app),
                label: const Text('ช่วย / เก็บ / เปิด'),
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

class SmokePainter extends CustomPainter {
  const SmokePainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final baseRect = Offset.zero & size;
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xF2151515), Color(0xCC242321), Color(0x0039322E)],
        stops: [0, 0.64, 1],
      ).createShader(baseRect);
    canvas.drawRect(baseRect, basePaint);

    final puffs = <Offset>[
      Offset(size.width * 0.10, size.height * 0.63),
      Offset(size.width * 0.31, size.height * 0.42),
      Offset(size.width * 0.53, size.height * 0.68),
      Offset(size.width * 0.76, size.height * 0.44),
      Offset(size.width * 0.94, size.height * 0.65),
    ];
    for (var index = 0; index < puffs.length; index++) {
      final drift =
          math.sin((phase * math.pi * 2) + index) * size.width * 0.018;
      final center = puffs[index] + Offset(drift, 0);
      final puffPaint = Paint()
        ..color = Colors.blueGrey.shade100.withValues(
          alpha: index.isEven ? 0.20 : 0.15,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size.width * 0.31,
          height: size.height * 0.30,
        ),
        puffPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SmokePainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class FlamePainter extends CustomPainter {
  const FlamePainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < 3; index++) {
      final flicker = math.sin(phase * math.pi * 2 + index * 1.7) * 0.08;
      final flameHeight = size.height * (0.62 + (index % 2) * 0.18 + flicker);
      final flameWidth = size.width * 0.42;
      final left = size.width * index / 3 + (size.width - flameWidth) / 2;
      final top = size.height - flameHeight;
      final path = Path()
        ..moveTo(left + flameWidth * 0.50, top)
        ..lineTo(left + flameWidth * 0.78, top + flameHeight * 0.30)
        ..lineTo(left + flameWidth, top + flameHeight * 0.18)
        ..lineTo(left + flameWidth * 0.76, top + flameHeight * 0.62)
        ..lineTo(left + flameWidth * 0.96, size.height)
        ..lineTo(left + flameWidth * 0.04, size.height)
        ..lineTo(left + flameWidth * 0.24, top + flameHeight * 0.60)
        ..lineTo(left, top + flameHeight * 0.24)
        ..lineTo(left + flameWidth * 0.38, top + flameHeight * 0.38)
        ..close();
      final flamePaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF0A2),
            Color(0xFFFFB331),
            Color(0xFFED5426),
            Color(0xFF9E2418),
          ],
        ).createShader(Rect.fromLTWH(left, top, flameWidth, flameHeight));
      canvas.drawPath(path, flamePaint);
    }
  }

  @override
  bool shouldRepaint(covariant FlamePainter oldDelegate) =>
      oldDelegate.phase != phase;
}

class PersonPainter extends CustomPainter {
  const PersonPainter({this.isCrouching = false, this.isVictim = false});

  final bool isCrouching;
  final bool isVictim;

  @override
  void paint(Canvas canvas, Size size) {
    final skin = Paint()
      ..color = isVictim ? const Color(0xFFB97F61) : const Color(0xFFD7A47C);
    final shirt = Paint()
      ..color = isVictim ? const Color(0xFF9E5948) : const Color(0xFF49849A);
    final trim = Paint()
      ..color = isVictim ? const Color(0xFFE4A77B) : const Color(0xFFB7D1D6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final pants = Paint()..color = const Color(0xFF34434C);
    final shoes = Paint()..color = const Color(0xFF202629);

    if (isCrouching) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(13, 14, 24, 14),
          const Radius.circular(5),
        ),
        shirt,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(13, 14, 24, 14),
          const Radius.circular(5),
        ),
        trim,
      );
      _drawLimb(canvas, const Rect.fromLTWH(15, 19, 7, 17), shirt, trim, -0.55);
      _drawLimb(canvas, const Rect.fromLTWH(34, 18, 7, 17), shirt, trim, 0.7);
      _drawLimb(canvas, const Rect.fromLTWH(14, 27, 17, 7), pants, null, 0.2);
      _drawLimb(canvas, const Rect.fromLTWH(5, 33, 15, 7), pants, null, -0.08);
      _drawHead(canvas, const Offset(39, 14), skin, shoes);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(11, 17, 20, 26),
          const Radius.circular(5),
        ),
        shirt,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(11, 17, 20, 26),
          const Radius.circular(5),
        ),
        trim,
      );
      _drawLimb(canvas, const Rect.fromLTWH(5, 20, 8, 25), shirt, trim, 0.15);
      _drawLimb(canvas, const Rect.fromLTWH(29, 20, 8, 25), shirt, trim, -0.15);
      _drawLimb(canvas, const Rect.fromLTWH(12, 40, 8, 23), pants, null, 0);
      _drawLimb(canvas, const Rect.fromLTWH(22, 40, 8, 23), pants, null, 0);
      _drawHead(canvas, const Offset(21, 10), skin, shoes);
    }
  }

  void _drawHead(Canvas canvas, Offset center, Paint skin, Paint shoes) {
    canvas.drawCircle(center, 7.5, skin);
    if (!isVictim) {
      final helmet = Paint()..color = const Color(0xFFF0B94F);
      final helmetPath = Path()
        ..moveTo(center.dx - 10, center.dy - 2)
        ..quadraticBezierTo(
          center.dx - 8,
          center.dy - 12,
          center.dx,
          center.dy - 11,
        )
        ..quadraticBezierTo(
          center.dx + 8,
          center.dy - 12,
          center.dx + 10,
          center.dy - 2,
        )
        ..lineTo(center.dx + 11, center.dy)
        ..lineTo(center.dx - 10, center.dy)
        ..close();
      canvas.drawPath(helmetPath, helmet);
      canvas.drawCircle(Offset(center.dx + 4, center.dy + 1), 1.3, shoes);
    }
  }

  void _drawLimb(
    Canvas canvas,
    Rect rect,
    Paint fill,
    Paint? outline,
    double angle,
  ) {
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(angle);
    final localRect = Rect.fromCenter(
      center: Offset.zero,
      width: rect.width,
      height: rect.height,
    );
    final limb = RRect.fromRectAndRadius(localRect, const Radius.circular(4));
    canvas.drawRRect(limb, fill);
    if (outline != null) canvas.drawRRect(limb, outline);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PersonPainter oldDelegate) =>
      oldDelegate.isCrouching != isCrouching ||
      oldDelegate.isVictim != isVictim;
}
