import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'day1_screen.dart';
import 'ui_sounds.dart';

class NewsIntroPage extends StatefulWidget {
  const NewsIntroPage({super.key, this.onDayCompleted});

  final VoidCallback? onDayCompleted;

  @override
  State<NewsIntroPage> createState() => _NewsIntroPageState();
}

class _NewsIntroPageState extends State<NewsIntroPage> {
  static const _dialogue = [
    'ด่วนครับ! ศูนย์เตือนภัยตรวจพบความผิดปกติของชั้นบรรยากาศขั้นรุนแรงทั่วทั้งเมือง',
    'เราจะต้องเผชิญกับภัยพิบัติวิปริตต่อเนื่องถึง 7 วันเต็ม ทั้งแผ่นดินไหว พายุ น้ำท่วม และไฟไหม้',
    'ใช้เวลาช่วงกลางวันซ่อมแซมบ้านและเตรียมอุปกรณ์ให้พร้อม ก่อนที่ภัยจะถล่มในทุกๆ คืน!',
    'เดี๋ยวก่อน... สัญญาณพลังงานประหลาดนี้ถูกส่งมาจากศูนย์วิจัยทางทิศเหนือ พวกเขากำลังทำอะไร—',
  ];

  Timer? _typingTimer;
  Timer? _flashTimer;
  int _dialogueIndex = 0;
  int _visibleCharacters = 0;
  int _flashCount = 0;
  bool _isTyping = true;
  bool _flashOn = false;

  @override
  void initState() {
    super.initState();
    _startTyping();
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _flashTimer?.cancel();
    super.dispose();
  }

  String get _currentDialogue => _dialogue[_dialogueIndex];

  void _startTyping() {
    _typingTimer?.cancel();
    _isTyping = true;
    _typingTimer = Timer.periodic(const Duration(milliseconds: 24), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_visibleCharacters >= _currentDialogue.length) {
        timer.cancel();
        setState(() => _isTyping = false);
        _startSignalFlashIfNeeded();
        return;
      }

      setState(() => _visibleCharacters++);
    });
  }

  void _advanceDialogue() {
    if (!_isTyping && _dialogueIndex >= _dialogue.length - 1) return;
    unawaited(UiSounds.tap());

    if (_isTyping) {
      _typingTimer?.cancel();
      setState(() {
        _visibleCharacters = _currentDialogue.length;
        _isTyping = false;
      });
      _startSignalFlashIfNeeded();
      return;
    }

    setState(() {
      _dialogueIndex++;
      _visibleCharacters = 0;
    });
    _startTyping();
  }

  void _startSignalFlashIfNeeded() {
    if (_dialogueIndex != _dialogue.length - 1 || _flashTimer != null) return;
    _flashCount = 0;
    _flashTimer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _flashCount++;
      setState(() => _flashOn = _flashCount.isOdd);
      if (_flashCount >= 6) {
        timer.cancel();
        _flashTimer = null;
        setState(() => _flashOn = false);
      }
    });
  }

  void _startDayOne() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Day1Screen(onEnterDayTwo: widget.onDayCompleted),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF08080B),
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBroadcastHeader(),
                      const SizedBox(height: 14),
                      const _NewsroomScene(),
                      const SizedBox(height: 14),
                      _buildDialogueBox(),
                      if (_dialogueIndex == _dialogue.length - 1 &&
                          !_isTyping) ...[
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            key: const Key('start-day-one-button'),
                            onPressed: _startDayOne,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFE53935),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'เริ่มต้นวันที่ 1',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _flashOn ? 0.62 : 0,
                  duration: const Duration(milliseconds: 70),
                  child: const ColoredBox(color: Color(0xFFFFE7E7)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBroadcastHeader() {
    return Row(
      children: [
        const Icon(Icons.sensors_rounded, color: Color(0xFFFF5252), size: 19),
        const SizedBox(width: 8),
        const Flexible(
          child: Text(
            'ถ่ายทอดสด · ศูนย์ข่าวฉุกเฉิน',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Color(0xFFE1DDE0),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF9B171B),
            borderRadius: BorderRadius.circular(5),
          ),
          child: const Text(
            'LIVE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDialogueBox() {
    return Material(
      color: const Color(0xFF171519),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: const Key('news-dialogue-tap-area'),
        onTap: _advanceDialogue,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 15, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF402327)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53935),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Text(
                    'ผู้ประกาศข่าว',
                    style: TextStyle(
                      color: Color(0xFFFF7773),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_dialogueIndex + 1} / ${_dialogue.length}',
                    style: const TextStyle(
                      color: Color(0xFF827D85),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _currentDialogue.substring(
                  0,
                  _visibleCharacters.clamp(0, _currentDialogue.length).toInt(),
                ),
                key: const Key('news-dialogue-text'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  height: 1.65,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 7),
              Align(
                alignment: Alignment.center,
                child: Text(
                  _isTyping
                      ? 'แตะเพื่อแสดงข้อความทั้งหมด'
                      : 'แตะเพื่อดำเนินเรื่องต่อ',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF8F8991),
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewsroomScene extends StatelessWidget {
  const _NewsroomScene();

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 520;
    final anchorSize = isCompact ? 78.0 : 106.0;

    return Container(
      key: const Key('newsroom-scene'),
      height: isCompact ? 235 : 250,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF5A2227)),
        gradient: const LinearGradient(
          colors: [Color(0xFF4A1118), Color(0xFF1B1015), Color(0xFF101015)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -55,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x55F44336), width: 27),
              ),
            ),
          ),
          Positioned(
            left: 18,
            top: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'BREAKING NEWS',
                  style: TextStyle(
                    color: Color(0xFFFF6B67),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'ประกาศเตือนภัยระดับสูงสุด',
                  style: TextStyle(
                    color: Color(0xFFF0E8EA),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: isCompact ? 16 : 22,
            right: isCompact ? 16 : 22,
            bottom: isCompact ? 16 : 18,
            child: SizedBox(
              height: isCompact ? 156 : 173,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      key: const Key('news-anchor-group'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: anchorSize,
                          height: anchorSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF271C20),
                            border: Border.all(
                              color: const Color(0xFFC74343),
                              width: 3,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/news_anchor.webp',
                              key: const Key('news-anchor-image'),
                              fit: BoxFit.cover,
                              width: anchorSize - 6,
                              height: anchorSize - 6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'ผู้ประกาศข่าว',
                          style: TextStyle(
                            color: Color(0xFFE5D9DB),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Container(
                      key: const Key('news-emergency-card'),
                      height: isCompact ? 146 : 150,
                      decoration: BoxDecoration(
                        color: const Color(0xFF17171D),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF3C343A)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: isCompact
                          ? Image.asset(
                              'assets/images/news_anchor.gif',
                              key: const Key('news-event-image'),
                              fit: BoxFit.cover,
                            )
                          : Row(
                              children: [
                                SizedBox(
                                  width: 148,
                                  height: 148,
                                  child: Image.asset(
                                    'assets/images/news_anchor.gif',
                                    key: const Key('news-event-image'),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.sensors_rounded,
                                              color: Color(0xFFFF5A55),
                                              size: 15,
                                            ),
                                            SizedBox(width: 6),
                                            Text(
                                              'ถ่ายทอดสด',
                                              style: TextStyle(
                                                color: Color(0xFFFF7773),
                                                fontSize: 10,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.6,
                                              ),
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'ภาพเหตุการณ์',
                                          style: TextStyle(
                                            color: Color(0xFFE9E2E5),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'รายงานสถานการณ์จากพื้นที่ประสบภัย',
                                          style: TextStyle(
                                            color: Color(0xFFB9B2B7),
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(height: 9, color: const Color(0xFFE53935)),
          ),
        ],
      ),
    );
  }
}
