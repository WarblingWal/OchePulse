import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class RulesGuideScreen extends StatelessWidget {
  const RulesGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlassBackground(
        accentGlow: AppColors.cyan,
        child: SafeArea(
          child: Column(
            children: [
              // Top Back Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    GlassCard(
                      padding: const EdgeInsets.all(10),
                      borderRadius: 14,
                      onTap: () => Navigator.of(context).pop(),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OCHEPULSE HANDBOOK',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w800,
                            color: AppColors.cyan,
                          ),
                        ),
                        Text(
                          'Rules & How to Play',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                  children: const [
                    _GuideSectionHeader(
                      title: '1. DARTS GAME MODES',
                      color: AppColors.neonGreen,
                    ),
                    SizedBox(height: 8),
                    _RuleCard(
                      title: '501 / 301 / 101 (Countdown)',
                      icon: Icons.gps_fixed_rounded,
                      color: AppColors.neonGreen,
                      body:
                          '• Players throw 1 dart closest to the bullseye to decide who throws first.\n'
                          '• Each player starts on 501 (or 301/101) and subtracts their 3-dart visit total each turn.\n'
                          '• Double Out (Standard): You must reach exactly 0 by hitting a Double or the Inner Bullseye (50). Leaving 1 or going below 0 is a Bust (your score resets to what it was at the start of that turn).\n'
                          '• Double In: You must hit any Double or Inner Bullseye before your points start counting.',
                    ),
                    SizedBox(height: 10),
                    _RuleCard(
                      title: 'Darts Scoring Basics',
                      icon: Icons.calculate_rounded,
                      color: AppColors.cyan,
                      body:
                          '• Single Segment: Face value (1–20).\n'
                          '• Double Ring (Outer narrow ring): 2x face value.\n'
                          '• Treble Ring (Inner narrow ring): 3x face value (Treble 20 = 60 pts; 3x T20 = 180 Maximum).\n'
                          '• Outer Bull (Green): 25 pts • Inner Bullseye (Red): 50 pts (counts as a Double).',
                    ),
                    SizedBox(height: 20),

                    _GuideSectionHeader(
                      title: '2. COMPETITION FORMATS',
                      color: AppColors.gold,
                    ),
                    SizedBox(height: 8),
                    _RuleCard(
                      title: 'League Season',
                      icon: Icons.table_chart_rounded,
                      color: AppColors.gold,
                      body:
                          '• Every player faces every other player twice (home & away legs).\n'
                          '• 2 points for a match win. Ties are separated by Leg Difference (Legs Won minus Legs Lost).',
                    ),
                    SizedBox(height: 10),
                    _RuleCard(
                      title: 'Knockout Cup',
                      icon: Icons.account_tree_rounded,
                      color: AppColors.gold,
                      body:
                          '• Sudden-death bracket! Players are randomly drawn into Semi-Finals.\n'
                          '• Winners automatically advance to the Grand Final to battle for the Championship Trophy.',
                    ),
                    SizedBox(height: 10),
                    _RuleCard(
                      title: 'Winner Stays On (King of the Oche)',
                      icon: Icons.local_fire_department_rounded,
                      color: AppColors.gold,
                      body:
                          '• Classic pub-style challenge mode.\n'
                          '• The winner remains on the board while the app automatically rotates the next challenger from your player list.',
                    ),
                    SizedBox(height: 10),
                    _RuleCard(
                      title: 'Round Robin & Head-to-Head',
                      icon: Icons.sports_kabaddi_rounded,
                      color: AppColors.gold,
                      body:
                          '• Round Robin: Everyone plays everyone once in a quick single-night mini-tournament.\n'
                          '• Head-to-Head: A direct Best-of-X series between two rivals.',
                    ),
                    SizedBox(height: 20),

                    _GuideSectionHeader(
                      title: '3. USING THE LIVE SCORER & ACADEMY',
                      color: AppColors.cyan,
                    ),
                    SizedBox(height: 8),
                    _RuleCard(
                      title: 'Match Scorer Shortcuts',
                      icon: Icons.touch_app_rounded,
                      color: AppColors.cyan,
                      body:
                          '• Tap to Edit Mistake: Made a typo? Tap your own score card in the bottom dock right after submitting to fix your last throw.\n'
                          '• BUST / 0 Button: Appears automatically once your score drops below 180.\n'
                          '• WIN Button: Appears whenever you are on a valid checkout (170 or below). Tap WIN to confirm your winning double and darts used.',
                    ),
                    SizedBox(height: 10),
                    _RuleCard(
                      title: 'The 90-Task Darts Academy',
                      icon: Icons.school_rounded,
                      color: AppColors.neonGreen,
                      body:
                          '• 30 Beginner, 30 Intermediate, and 30 Expert drills.\n'
                          '• Fewer darts = better Personal Best! Complete all 30 tasks in a tier to unlock the Bronze, Silver, or Gold Academy Crest on your profile.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideSectionHeader extends StatelessWidget {
  final String title;
  final Color color;
  const _GuideSectionHeader({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        letterSpacing: 2,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  final String title;
  final String body;
  final IconData icon;
  final Color color;

  const _RuleCard({
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 18,
      borderColor: color.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
