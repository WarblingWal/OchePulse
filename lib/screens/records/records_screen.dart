import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/player_avatar.dart';
import '../../models/competition_model.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';

class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return StreamBuilder<List<PlayerModel>>(
      stream: firebaseService.watchPlayers(),
      builder: (context, playerSnap) {
        if (playerSnap.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.gold),
          );
        }

        final players = playerSnap.data ?? [];

        return StreamBuilder<List<CompetitionModel>>(
          stream: firebaseService.watchCompetitions(),
          builder: (context, compSnap) {
            final crownedComps = (compSnap.data ?? [])
                .where((c) => c.isCompleted)
                .toList();

            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                // 1. Trophy Cabinet (Competition Champions)
                const _SectionTitle(
                  title: 'TROPHY CABINET',
                  color: AppColors.gold,
                ),
                const SizedBox(height: 10),
                if (crownedComps.isEmpty)
                  GlassCard(
                    borderColor: AppColors.gold.withValues(alpha: 0.3),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.emoji_events_rounded,
                          color: AppColors.gold,
                          size: 34,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'No trophies awarded yet — finish a League, Knockout, or Head-to-Head competition to engrave the winner here!',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...crownedComps.map((c) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        borderColor: AppColors.gold.withValues(alpha: 0.5),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.gold.withValues(alpha: 0.18),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.emoji_events_rounded,
                                color: AppColors.gold,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.name,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${c.format} • ${c.gameMode}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.white.withValues(
                                        alpha: 0.6,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              c.championName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: AppColors.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 20),

                // 2. All-Time Family Hall of Fame Records
                const _SectionTitle(
                  title: 'ALL-TIME LEAGUE RECORDS',
                  color: AppColors.neonGreen,
                ),
                const SizedBox(height: 10),

                if (players.isEmpty)
                  GlassCard(
                    child: Text(
                      'Add players and play matches to start setting family records!',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                  )
                else
                  ..._buildAllTimeRecords(players),
              ],
            );
          },
        );
      },
    );
  }

  List<Widget> _buildAllTimeRecords(List<PlayerModel> players) {
    PlayerModel bestAvg = players.first;
    PlayerModel bestFinish = players.first;
    PlayerModel most180s = players.first;
    PlayerModel longestStreak = players.first;
    PlayerModel biggestWin = players.first;
    PlayerModel? bestLegPlayer;

    for (final p in players) {
      if (p.highestMatchAvg > bestAvg.highestMatchAvg) {
        bestAvg = p;
      }
      if (p.bestFinish > bestFinish.bestFinish) {
        bestFinish = p;
      }
      if (p.count180s > most180s.count180s) {
        most180s = p;
      }
      if (p.longestWinStreak > longestStreak.longestWinStreak) {
        longestStreak = p;
      }
      if (p.biggestWinMargin > biggestWin.biggestWinMargin) {
        biggestWin = p;
      }
      if (p.bestLegDarts > 0 &&
          (bestLegPlayer == null ||
              p.bestLegDarts < bestLegPlayer.bestLegDarts)) {
        bestLegPlayer = p;
      }
    }

    final records = [
      _RecordCard(
        title: 'Highest Match 3-Dart Average',
        value: bestAvg.highestMatchAvg == 0
            ? '-'
            : bestAvg.highestMatchAvg.toStringAsFixed(1),
        holder: bestAvg.highestMatchAvg == 0 ? null : bestAvg,
        icon: Icons.speed_rounded,
      ),
      _RecordCard(
        title: 'Highest Checkout Finish',
        value: bestFinish.bestFinish == 0 ? '-' : '${bestFinish.bestFinish}',
        holder: bestFinish.bestFinish == 0 ? null : bestFinish,
        icon: Icons.bolt_rounded,
      ),
      _RecordCard(
        title: 'Fewest Darts Leg (Best Leg)',
        value: bestLegPlayer == null
            ? '-'
            : '${bestLegPlayer.bestLegDarts} darts',
        holder: bestLegPlayer,
        icon: Icons.timer_rounded,
      ),
      _RecordCard(
        title: 'Most Career 180s',
        value: most180s.count180s == 0 ? '-' : '${most180s.count180s}',
        holder: most180s.count180s == 0 ? null : most180s,
        icon: Icons.whatshot_rounded,
      ),
      _RecordCard(
        title: 'Longest Win Streak',
        value: longestStreak.longestWinStreak == 0
            ? '-'
            : '${longestStreak.longestWinStreak} wins',
        holder: longestStreak.longestWinStreak == 0 ? null : longestStreak,
        icon: Icons.local_fire_department_rounded,
      ),
      _RecordCard(
        title: 'Biggest Margin Victory',
        value: biggestWin.biggestWinMargin == 0 ? '-' : biggestWin.biggestWin,
        holder: biggestWin.biggestWinMargin == 0 ? null : biggestWin,
        icon: Icons.military_tech_rounded,
      ),
    ];

    return records
        .map(
          (r) => Padding(padding: const EdgeInsets.only(bottom: 10), child: r),
        )
        .toList();
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final Color color;
  const _SectionTitle({required this.title, required this.color});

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

class _RecordCard extends StatelessWidget {
  final String title;
  final String value;
  final PlayerModel? holder;
  final IconData icon;

  const _RecordCard({
    required this.title,
    required this.value,
    required this.holder,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final accent = holder != null
        ? Color(holder!.colorValue)
        : AppColors.neonGreen;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 18,
      borderColor: accent.withValues(alpha: 0.35),
      child: Row(
        children: [
          if (holder != null)
            PlayerAvatar(
              name: holder!.name,
              photoUrl: holder!.photoUrl,
              accentColor: accent,
              radius: 22,
            )
          else
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.white10,
              child: Icon(icon, color: Colors.white54, size: 22),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  holder?.name ?? 'Unclaimed Record',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
