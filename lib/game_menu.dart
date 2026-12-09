import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'ui_sounds.dart';

class GameMenuPage extends StatelessWidget {
  const GameMenuPage({
    super.key,
    required this.onPlay,
    required this.onOpenLegacyMenu,
  });

  final VoidCallback onPlay;
  final VoidCallback onOpenLegacyMenu;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09090D),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 700;
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.emergency_rounded,
                            color: Color(0xFFE53935),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'SURVIVAL BROADCAST',
                            style: TextStyle(
                              color: Color(0xFFB7B7C2),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.8,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF351214),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'DAY 0',
                              style: TextStyle(
                                color: Color(0xFFFF7773),
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: wide ? 58 : 42),
                      Container(
                        padding: EdgeInsets.all(wide ? 34 : 24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF211014), Color(0xFF111116)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: const Color(0xFF392126)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'SURVIVE THE NEXT 7 DAYS',
                              style: TextStyle(
                                color: Color(0xFFFF7773),
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                              ),
                            ),
                            const SizedBox(height: 13),
                            Text(
                              '7 Days\nSurvival',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: wide ? 68 : 54,
                                height: 0.98,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -2,
                              ),
                            ),
                            const SizedBox(height: 15),
                            const Text(
                              'กลางวันเตรียมตัว กลางคืนเอาชีวิตรอด',
                              style: TextStyle(
                                color: Color(0xFFC4BFC3),
                                fontSize: 15,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 30),
                            Row(
                              children: List<Widget>.generate(7, (index) {
                                final isFirstDay = index == 0;
                                return Expanded(
                                  child: Container(
                                    height: 5,
                                    margin: EdgeInsets.only(
                                      right: index == 6 ? 0 : 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isFirstDay
                                          ? const Color(0xFFE53935)
                                          : const Color(0xFF39363B),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 26),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                key: const Key('play-button'),
                                onPressed: onPlay,
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('Play'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFE53935),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 17,
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Theme(
                        data: Theme.of(context).copyWith(
                          dividerColor: Colors.transparent,
                          splashColor: const Color(0x22FFFFFF),
                          highlightColor: const Color(0x11FFFFFF),
                        ),
                        child: ExpansionTile(
                          key: const Key('legacy-menu-expansion'),
                          onExpansionChanged: (_) {
                            unawaited(UiSounds.tap());
                          },
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          collapsedIconColor: const Color(0xFF8F8D96),
                          iconColor: const Color(0xFFE0E0E5),
                          title: const Text(
                            'เมนูเดิม',
                            style: TextStyle(
                              color: Color(0xFFD8D6DC),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: const Text(
                            'พับเก็บไว้ — เปิดเดโมและภารกิจเดิม',
                            style: TextStyle(
                              color: Color(0xFF85838C),
                              fontSize: 12,
                            ),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                              child: SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  key: const Key('open-legacy-menu-button'),
                                  onPressed: onOpenLegacyMenu,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFFD8D6DC),
                                    side: const BorderSide(
                                      color: Color(0xFF48454D),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                  ),
                                  child: const Text('เปิดเมนู 7 Day Escape'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
