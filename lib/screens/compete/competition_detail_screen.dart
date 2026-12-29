import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/competition_model.dart';
import '../../models/group_model.dart';
import '../../models/match_model.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';
import '../match/live_match_screen.dart';

class CompetitionDetailScreen extends StatefulWidget {
  final CompetitionModel competition;
  final List<PlayerModel> allPlayers;

  const CompetitionDetailScreen({
    super.key,
    required this.competition,
    required this.allPlayers,
  });

  @override
  State<CompetitionDetailScreen> createState() =>
      _CompetitionDetailScreenState();
}

class _CompetitionDetailScreenState extends State<CompetitionDetailScreen> {
  final _firebaseService = FirebaseService();
  int _subTab = 0; // 0: Fixtures, 1: Standings, 2: Comp Stats

  PlayerModel _findPlayer(String id, String fallbackName) {
    final found = widget.allPlayers.where((p) => p.id == id);
    if (found.isNotEmpty) {
      return found.first;
    }
    return PlayerModel(id: id, name: fallbackName);
  }

  void _playFixture(CompetitionModel comp, CompetitionFixture fix) {
    final p1 = _findPlayer(fix.player1Id, fix.player1Name);
    final p2 = _findPlayer(fix.player2Id, fix.player2Name);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveMatchScreen(
          player1: p1,
          player2: p2,
          gameMode: comp.gameMode,
          doubleIn: false,
          doubleOut: comp.doubleOut,
          setsToWin: comp.setsToWin,
          legsPerSet: comp.legsPerSet,
          legsToWin: comp.legsToWin,
          competitionId: comp.id,
          competitionName: comp.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlassBackground(
        accentGlow: AppColors.gold,
        child: SafeArea(
          child: StreamBuilder<List<CompetitionModel>>(
            stream: _firebaseService.watchCompetitions(),
            builder: (context, compSnap) {
              final allComps = compSnap.data ?? [];
              final comp = allComps.firstWhere(
                (c) => c.id == widget.competition.id,
                orElse: () => widget.competition,
              );

              return Column(
                children: [
                  // Top Bar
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                comp.setsToWin > 1
                                    ? '${comp.format.toUpperCase()} • ${comp.gameMode} • FIRST TO ${comp.setsToWin} SETS (${comp.legsPerSet} LEGS)'
                                    : '${comp.format.toUpperCase()} • ${comp.gameMode} • FIRST TO ${comp.legsToWin} ${comp.legsToWin == 1 ? 'LEG' : 'LEGS'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.gold,
                                ),
                              ),
                              Text(
                                comp.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Trophy Champion Banner (if crowned)
                  if (comp.isCompleted)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                      child: GlassCard(
                        borderColor: AppColors.gold,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.emoji_events_rounded,
                              color: AppColors.gold,
                              size: 36,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'TOURNAMENT CHAMPION',
                                    style: TextStyle(
                                      fontSize: 10,
                                      letterSpacing: 1.8,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                  Text(
                                    comp.championName,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Sub-Tab Selector
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Row(
                      children: [
                        _SubTabPill(
                          label: 'Fixtures',
                          selected: _subTab == 0,
                          onTap: () => setState(() => _subTab = 0),
                        ),
                        const SizedBox(width: 8),
                        _SubTabPill(
                          label: 'Table',
                          selected: _subTab == 1,
                          onTap: () => setState(() => _subTab = 1),
                        ),
                        const SizedBox(width: 8),
                        _SubTabPill(
                          label: 'Comp Stats',
                          selected: _subTab == 2,
                          onTap: () => setState(() => _subTab = 2),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: StreamBuilder<GroupModel?>(
                      stream: _firebaseService.watchCurrentGroup(),
                      builder: (context, groupSnap) {
                        final group = groupSnap.data;
                        final isAdmin =
                            group == null ||
                            group.adminDeviceId.isEmpty ||
                            group.adminDeviceId ==
                                FirebaseService.currentDeviceId;

                        return StreamBuilder<List<MatchModel>>(
                          stream: _firebaseService.watchCompetitionMatches(
                            comp.id,
                          ),
                          builder: (context, matchSnap) {
                            final compMatches = matchSnap.data ?? [];

                            if (_subTab == 0) {
                              return _buildFixturesList(
                                comp,
                                compMatches,
                                isAdmin,
                              );
                            } else if (_subTab == 1) {
                              return _buildStandingsTable(comp, compMatches);
                            } else {
                              return _buildCompStats(comp, compMatches);
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFixturesList(
    CompetitionModel comp,
    List<MatchModel> compMatches,
    bool isAdmin,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      itemCount: comp.fixtures.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final fix = comp.fixtures[index];
        return GestureDetector(
          onLongPress: (!isAdmin || !fix.completed)
              ? null
              : () async {
                  final matching = compMatches.where(
                    (m) =>
                        (m.player1Id == fix.player1Id &&
                            m.player2Id == fix.player2Id) ||
                        (m.player1Id == fix.player2Id &&
                            m.player2Id == fix.player1Id),
                  );
                  if (matching.isEmpty) {
                    return;
                  }
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: AppColors.bgMid,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      title: const Text('Delete Competition Match?'),
                      content: Text(
                        'Delete ${fix.player1Name} vs ${fix.player2Name} from this competition\'s recorded results?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.crimson,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await _firebaseService.deleteMatch(matching.first.id);
                  }
                },
          child: GlassCard(
            borderColor: fix.completed
                ? Colors.white12
                : AppColors.neonGreen.withValues(alpha: 0.45),
            onTap: fix.completed ? null : () => _playFixture(comp, fix),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      fix.roundLabel.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w800,
                        color: fix.completed
                            ? Colors.white54
                            : AppColors.neonGreen,
                      ),
                    ),
                    if (!fix.completed)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.neonGreen,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'PLAY NOW',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        fix.player1Name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: fix.winnerId == fix.player1Id
                              ? FontWeight.w900
                              : FontWeight.w700,
                          color: fix.winnerId == fix.player1Id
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
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        !fix.completed
                            ? 'VS'
                            : (comp.setsToWin > 1
                                  ? '${fix.player1Sets} - ${fix.player2Sets} (${fix.player1Legs}-${fix.player2Legs})'
                                  : '${fix.player1Legs} - ${fix.player2Legs}'),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        fix.player2Name,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: fix.winnerId == fix.player2Id
                              ? FontWeight.w900
                              : FontWeight.w700,
                          color: fix.winnerId == fix.player2Id
                              ? AppColors.neonGreen
                              : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStandingsTable(
    CompetitionModel comp,
    List<MatchModel> compMatches,
  ) {
    final Map<String, _CompRow> table = {};
    for (final pid in comp.participantIds) {
      final p = _findPlayer(pid, 'Player');
      table[pid] = _CompRow(playerId: pid, name: p.name);
    }

    for (final m in compMatches) {
      final r1 = table[m.player1Id];
      final r2 = table[m.player2Id];
      if (r1 != null) {
        r1.played++;
        r1.legsFor += m.player1Legs;
        r1.legsAgainst += m.player2Legs;
        if (m.winnerId == m.player1Id) {
          r1.won++;
          r1.points += 2;
        }
      }
      if (r2 != null) {
        r2.played++;
        r2.legsFor += m.player2Legs;
        r2.legsAgainst += m.player1Legs;
        if (m.winnerId == m.player2Id) {
          r2.won++;
          r2.points += 2;
        }
      }
    }

    final rows = table.values.toList()
      ..sort((a, b) {
        final ptsCmp = b.points.compareTo(a.points);
        if (ptsCmp != 0) {
          return ptsCmp;
        }
        return (b.legsFor - b.legsAgainst).compareTo(a.legsFor - a.legsAgainst);
      });

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        GlassCard(
          child: Column(
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'PLAYER',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: Text('P', textAlign: TextAlign.right),
                  ),
                  SizedBox(
                    width: 34,
                    child: Text('W', textAlign: TextAlign.right),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text('LD', textAlign: TextAlign.right),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text('PTS', textAlign: TextAlign.right),
                  ),
                ],
              ),
              const Divider(height: 18, color: Colors.white12),
              ...rows.map((r) {
                final legDiff = r.legsFor - r.legsAgainst;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        child: Text('${r.played}', textAlign: TextAlign.right),
                      ),
                      SizedBox(
                        width: 34,
                        child: Text('${r.won}', textAlign: TextAlign.right),
                      ),
                      SizedBox(
                        width: 40,
                        child: Text(
                          legDiff >= 0 ? '+$legDiff' : '$legDiff',
                          textAlign: TextAlign.right,
                        ),
                      ),
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${r.points}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.neonGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        if (!comp.isCompleted && rows.isNotEmpty) ...[
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () async {
              final leader = rows.first;
              await _firebaseService.crownCompetitionChampion(
                competitionId: comp.id,
                competitionName: comp.name,
                championId: leader.playerId,
                championName: leader.name,
              );
            },
            icon: const Icon(Icons.emoji_events_rounded),
            label: Text('Crown ${rows.first.name} Champion & End Comp'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCompStats(CompetitionModel comp, List<MatchModel> compMatches) {
    int highFinish = 0;
    String highFinishPlayer = '-';
    int total180s = 0;

    for (final m in compMatches) {
      total180s += m.player1Count180 + m.player2Count180;
      if (m.player1BestFinish > highFinish) {
        highFinish = m.player1BestFinish;
        highFinishPlayer = m.player1Name;
      }
      if (m.player2BestFinish > highFinish) {
        highFinish = m.player2BestFinish;
        highFinishPlayer = m.player2Name;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        GlassCard(
          child: Column(
            children: [
              _CompStatRow(
                label: 'Matches Played',
                value: '${compMatches.length}',
              ),
              const Divider(height: 22, color: Colors.white12),
              _CompStatRow(
                label: 'Tournament High Checkout',
                value: highFinish == 0
                    ? '-'
                    : '$highFinish ($highFinishPlayer)',
              ),
              const Divider(height: 22, color: Colors.white12),
              _CompStatRow(label: 'Tournament 180s', value: '$total180s'),
            ],
          ),
        ),
      ],
    );
  }
}

class _SubTabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppColors.gold.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.gold : Colors.white12,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: selected ? AppColors.gold : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompStatRow extends StatelessWidget {
  final String label;
  final String value;
  const _CompStatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _CompRow {
  final String playerId;
  final String name;
  int played = 0;
  int won = 0;
  int legsFor = 0;
  int legsAgainst = 0;
  int points = 0;

  _CompRow({required this.playerId, required this.name});
}
