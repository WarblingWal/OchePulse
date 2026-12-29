import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/player_avatar.dart';
import '../../models/group_model.dart';
import '../../models/match_model.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';
import '../match/match_setup_screen.dart';
import '../players/player_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return StreamBuilder<GroupModel?>(
      stream: firebaseService.watchCurrentGroup(),
      builder: (context, groupSnap) {
        final group = groupSnap.data;
        final isAdmin =
            group == null ||
            group.adminDeviceId.isEmpty ||
            group.adminDeviceId == FirebaseService.currentDeviceId;

        return StreamBuilder<List<PlayerModel>>(
          stream: firebaseService.watchPlayers(),
          builder: (context, playerSnap) {
            if (playerSnap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.neonGreen),
              );
            }

            final players = List<PlayerModel>.from(playerSnap.data ?? []);

            return StreamBuilder<List<MatchModel>>(
              stream: firebaseService.watchRecentMatches(limit: 100),
              builder: (context, matchSnap) {
                final allMatches = matchSnap.data ?? [];
                final recentMatches = allMatches.take(10).toList();

                // Compute competitive-only P & W from matches with competitionId
                final Map<String, int> compPlayed = {};
                final Map<String, int> compWon = {};
                for (final m in allMatches) {
                  if (m.competitionId.isEmpty) {
                    continue;
                  }
                  compPlayed[m.player1Id] = (compPlayed[m.player1Id] ?? 0) + 1;
                  compPlayed[m.player2Id] = (compPlayed[m.player2Id] ?? 0) + 1;
                  if (m.winnerId.isNotEmpty) {
                    compWon[m.winnerId] = (compWon[m.winnerId] ?? 0) + 1;
                  }
                }

                // Sort standings by competitive wins, then 3-dart average
                players.sort((a, b) {
                  final winCmp = (compWon[b.id] ?? 0).compareTo(
                    compWon[a.id] ?? 0,
                  );
                  if (winCmp != 0) {
                    return winCmp;
                  }
                  return b.threeDartAverage.compareTo(a.threeDartAverage);
                });

                final hasCompetitiveWins = players.any(
                  (p) => (compWon[p.id] ?? 0) > 0,
                );
                final leader = (players.isNotEmpty && hasCompetitiveWins)
                    ? players.first
                    : null;
                final leaderAccent = leader != null
                    ? Color(leader.colorValue)
                    : AppColors.neonGreen;

                return ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    // 1. Reigning League Leader / Champion Spotlight Card
                    if (leader != null)
                      GlassCard(
                        borderColor: leaderAccent.withValues(alpha: 0.5),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PlayerDetailScreen(
                                player: leader,
                                allPlayers: players,
                              ),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            PlayerAvatar(
                              name: leader.name,
                              photoUrl: leader.photoUrl,
                              accentColor: leaderAccent,
                              radius: 32,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.emoji_events_rounded,
                                        size: 15,
                                        color: AppColors.gold,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'LEAGUE LEADER',
                                        style: TextStyle(
                                          fontSize: 11,
                                          letterSpacing: 1.8,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.gold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    leader.name,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '"${leader.tagline}"',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      color: Colors.white.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  leader.threeDartAverage.toStringAsFixed(1),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    color: leaderAccent,
                                  ),
                                ),
                                Text(
                                  '3-DART AVG',
                                  style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 1,
                                    color: Colors.white.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    else
                      GlassCard(
                        borderColor: AppColors.neonGreen.withValues(alpha: 0.4),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MatchSetupScreen(),
                            ),
                          );
                        },
                        child: const Row(
                          children: [
                            Icon(
                              Icons.sports_esports_rounded,
                              size: 36,
                              color: AppColors.neonGreen,
                            ),
                            SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Add your 4 family players in the Players tab, then tap PLAY to start your first match!',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),

                    // 2. Family Standings Mini-Table
                    _SectionHeader(title: 'FAMILY STANDINGS'),
                    const SizedBox(height: 8),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: players.isEmpty
                          ? Text(
                              'Standings will appear here once players join.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            )
                          : Column(
                              children: [
                                Row(
                                  children: [
                                    const SizedBox(width: 24),
                                    const Expanded(
                                      child: Text(
                                        'PLAYER',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white54,
                                        ),
                                      ),
                                    ),
                                    _HeaderCell('P'),
                                    _HeaderCell('W'),
                                    _HeaderCell('AVG'),
                                    _HeaderCell('HI-CO'),
                                  ],
                                ),
                                const Divider(
                                  height: 16,
                                  color: Colors.white12,
                                ),
                                ...List.generate(players.length, (i) {
                                  final p = players[i];
                                  final accent = Color(p.colorValue);
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: GestureDetector(
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => PlayerDetailScreen(
                                              player: p,
                                              allPlayers: players,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 24,
                                            child: Text(
                                              '${i + 1}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w900,
                                                color: i == 0
                                                    ? AppColors.gold
                                                    : Colors.white60,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: BoxDecoration(
                                                    color: accent,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    p.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          _StatCell('${compPlayed[p.id] ?? 0}'),
                                          _StatCell(
                                            '${compWon[p.id] ?? 0}',
                                            color: AppColors.neonGreen,
                                          ),
                                          _StatCell(
                                            p.threeDartAverage.toStringAsFixed(
                                              1,
                                            ),
                                          ),
                                          _StatCell(
                                            p.bestFinish == 0
                                                ? '-'
                                                : '${p.bestFinish}',
                                            color: AppColors.cyan,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                    ),
                    const SizedBox(height: 18),

                    // 3. Hot Form & League Highlights Strip
                    if (players.isNotEmpty) ...[
                      _SectionHeader(title: 'LEAGUE HIGHLIGHTS'),
                      const SizedBox(height: 8),
                      _buildHighlightsRow(players),
                      const SizedBox(height: 18),
                    ],

                    // 4. Recent Matches Live Feed
                    _SectionHeader(title: 'RECENT RESULTS'),
                    const SizedBox(height: 8),
                    if (recentMatches.isEmpty)
                      GlassCard(
                        child: Text(
                          'No matches played yet — tap PLAY in the top-right corner to throw the first dart!',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ),
                      )
                    else
                      ...recentMatches.map((m) {
                        final p1Won = m.winnerId == m.player1Id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GestureDetector(
                            onLongPress: !isAdmin
                                ? null
                                : () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        backgroundColor: AppColors.bgMid,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        title: const Text(
                                          'Delete Match Result?',
                                        ),
                                        content: Text(
                                          m.setsToWin > 1
                                              ? 'Remove ${m.player1Name} vs ${m.player2Name} (${m.player1Sets}-${m.player2Sets} Sets, ${m.player1Legs}-${m.player2Legs} Legs) from recent results?'
                                              : 'Remove ${m.player1Name} vs ${m.player2Name} (${m.player1Legs}-${m.player2Legs}) from recent results?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(ctx).pop(false),
                                            child: const Text('Cancel'),
                                          ),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.crimson,
                                              foregroundColor: Colors.white,
                                            ),
                                            onPressed: () =>
                                                Navigator.of(ctx).pop(true),
                                            child: const Text('Delete'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed == true) {
                                      await firebaseService.deleteMatch(m.id);
                                    }
                                  },
                            child: GlassCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              borderRadius: 18,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${m.competitionName} • ${m.gameMode}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.cyan.withValues(
                                            alpha: 0.9,
                                          ),
                                        ),
                                      ),
                                      if (m.player1BestLeg > 0 ||
                                          m.player2BestLeg > 0)
                                        Text(
                                          'Best Leg: ${_bestMatchLeg(m)} darts',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.white.withValues(
                                              alpha: 0.6,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          m.player1Name,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: p1Won
                                                ? FontWeight.w900
                                                : FontWeight.w600,
                                            color: p1Won
                                                ? AppColors.neonGreen
                                                : Colors.white,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          m.setsToWin > 1
                                              ? '${m.player1Sets} - ${m.player2Sets} (${m.player1Legs}-${m.player2Legs})'
                                              : '${m.player1Legs} - ${m.player2Legs}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          m.player2Name,
                                          textAlign: TextAlign.right,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: !p1Won
                                                ? FontWeight.w900
                                                : FontWeight.w600,
                                            color: !p1Won
                                                ? AppColors.neonGreen
                                                : Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${m.player1Avg.toStringAsFixed(1)} avg',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.white.withValues(
                                            alpha: 0.55,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${m.player2Avg.toStringAsFixed(1)} avg',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.white.withValues(
                                            alpha: 0.55,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  int _bestMatchLeg(MatchModel m) {
    if (m.player1BestLeg == 0) {
      return m.player2BestLeg;
    }
    if (m.player2BestLeg == 0) {
      return m.player1BestLeg;
    }
    return m.player1BestLeg < m.player2BestLeg
        ? m.player1BestLeg
        : m.player2BestLeg;
  }

  Widget _buildHighlightsRow(List<PlayerModel> players) {
    PlayerModel topCo = players.first;
    PlayerModel top180 = players.first;
    for (final p in players) {
      if (p.bestFinish > topCo.bestFinish) {
        topCo = p;
      }
      if (p.count180s > top180.count180s) {
        top180 = p;
      }
    }

    return Row(
      children: [
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.all(12),
            borderRadius: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HIGHEST CHECKOUT',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.cyan,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  topCo.bestFinish == 0 ? '-' : '${topCo.bestFinish}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  topCo.bestFinish == 0 ? 'None yet' : topCo.name,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.all(12),
            borderRadius: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MOST 180s',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${top180.count180s}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  top180.count180s == 0 ? 'None yet' : top180.name,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        letterSpacing: 2,
        fontWeight: FontWeight.w800,
        color: AppColors.neonGreen,
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String label;
  const _HeaderCell(this.label);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      child: Text(
        label,
        textAlign: TextAlign.right,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Colors.white54,
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String value;
  final Color color;
  const _StatCell(this.value, {this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      child: Text(
        value,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
