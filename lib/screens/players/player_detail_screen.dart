import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/player_avatar.dart';
import '../../models/group_model.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';
import 'player_edit_sheet.dart';

class PlayerDetailScreen extends StatelessWidget {
  final PlayerModel player;
  final List<PlayerModel> allPlayers;

  const PlayerDetailScreen({
    super.key,
    required this.player,
    required this.allPlayers,
  });

  String _findOpponentByName(String id) {
    final found = allPlayers.where((p) => p.id == id);
    return found.isNotEmpty ? found.first.name : 'Unknown';
  }

  String get _favouriteOpponent {
    if (player.winsVsOpponent.isEmpty) return '-';
    final sorted = player.winsVsOpponent.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.first;
    return '${_findOpponentByName(top.key)} (${top.value}W)';
  }

  String get _nemesisOpponent {
    if (player.lossesVsOpponent.isEmpty) return '-';
    final sorted = player.lossesVsOpponent.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.first;
    return '${_findOpponentByName(top.key)} (${top.value}L)';
  }

  @override
  Widget build(BuildContext context) {
    final accent = Color(player.colorValue);

    return Scaffold(
      body: GlassBackground(
        accentGlow: accent,
        child: SafeArea(
          child: Column(
            children: [
              // Top Back + Edit Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    Text(
                      'PLAYER PROFILE',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      borderRadius: 14,
                      borderColor: accent.withValues(alpha: 0.45),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => PlayerEditSheet(
                            existingPlayer: player,
                            onDeleted: () {
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          Icon(Icons.edit_rounded, size: 16, color: accent),
                          const SizedBox(width: 5),
                          Text(
                            'Edit',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: accent,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero Player Card
                      GlassCard(
                        borderColor: accent.withValues(alpha: 0.45),
                        child: Column(
                          children: [
                            PlayerAvatar(
                              name: player.name,
                              photoUrl: player.photoUrl,
                              accentColor: accent,
                              radius: 44,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              player.name,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '"${player.tagline}"',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                                color: accent.withValues(alpha: 0.9),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _HeroMetric(
                                  label: '3-DART AVG',
                                  value: player.threeDartAverage
                                      .toStringAsFixed(1),
                                  color: accent,
                                ),
                                _HeroMetric(
                                  label: 'WIN RATE',
                                  value:
                                      '${player.winPercentage.toStringAsFixed(0)}%',
                                  color: Colors.white,
                                ),
                                _HeroMetric(
                                  label: 'MATCHES',
                                  value:
                                      '${player.matchesWon}/${player.matchesPlayed}',
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Option B: Unclaimed Profile Banner (Claim with 6-Char Code / Admin View Code)
                      if (player.ownerDeviceId.isEmpty) ...[
                        StreamBuilder<GroupModel?>(
                          stream: FirebaseService().watchCurrentGroup(),
                          builder: (context, groupSnap) {
                            final group = groupSnap.data;
                            final isAdmin =
                                group == null ||
                                group.adminDeviceId.isEmpty ||
                                group.adminDeviceId ==
                                    FirebaseService.currentDeviceId;

                            return GlassCard(
                              borderColor: AppColors.cyan.withValues(
                                alpha: 0.5,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.verified_user_rounded,
                                        color: AppColors.cyan,
                                        size: 20,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'UNCLAIMED PLAYER PROFILE',
                                        style: TextStyle(
                                          fontSize: 11,
                                          letterSpacing: 1.6,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.cyan,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Is this you? Enter the 6-character Claim Code from your Group Admin to link this profile & stats to your phone.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                  ),
                                  if (isAdmin &&
                                      player.claimCode.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.gold.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.gold.withValues(
                                            alpha: 0.4,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Admin Claim Code: ${player.claimCode}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.gold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              Clipboard.setData(
                                                ClipboardData(
                                                  text: player.claimCode,
                                                ),
                                              );
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Copied claim code: ${player.claimCode}',
                                                  ),
                                                ),
                                              );
                                            },
                                            child: const Icon(
                                              Icons.copy_rounded,
                                              size: 18,
                                              color: AppColors.gold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        final codeController =
                                            TextEditingController();
                                        showDialog(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            backgroundColor: AppColors.bgMid,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            title: Text('Claim ${player.name}'),
                                            content: TextField(
                                              controller: codeController,
                                              textCapitalization:
                                                  TextCapitalization.characters,
                                              decoration: const InputDecoration(
                                                labelText:
                                                    '6-Character Claim Code',
                                              ),
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.of(ctx).pop(),
                                                child: const Text('Cancel'),
                                              ),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppColors.cyan,
                                                  foregroundColor: Colors.black,
                                                ),
                                                onPressed: () async {
                                                  final ok =
                                                      await FirebaseService()
                                                          .claimPlayerProfile(
                                                            playerId: player.id,
                                                            enteredCode:
                                                                codeController
                                                                    .text,
                                                          );
                                                  if (!ctx.mounted) {
                                                    return;
                                                  }
                                                  Navigator.of(ctx).pop();
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          ok
                                                              ? 'Profile claimed! Your Academy & group stats are now synced.'
                                                              : 'Invalid Claim Code — ask your Group Admin to check it.',
                                                        ),
                                                      ),
                                                    );
                                                    if (ok) {
                                                      Navigator.of(context)
                                                          .pop();
                                                    }
                                                  }
                                                },
                                                child: const Text(
                                                  'Claim Profile',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.person_pin_rounded,
                                      ),
                                      label: const Text(
                                        'Claim This Profile',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.cyan,
                                        foregroundColor: Colors.black,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Checkouts & Scoring Grid
                      _SectionTitle(
                        title: 'SCORING & CHECKOUTS',
                        color: accent,
                      ),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.65,
                        children: [
                          _StatTile(
                            label: 'Best Finish',
                            value: player.bestFinish == 0
                                ? '-'
                                : '${player.bestFinish}',
                            icon: Icons.bolt_rounded,
                            accent: accent,
                          ),
                          _StatTile(
                            label: 'Favourite Double',
                            value: player.favouriteDouble,
                            icon: Icons.gps_fixed_rounded,
                            accent: accent,
                          ),
                          _StatTile(
                            label: 'Best Leg',
                            value: player.bestLegDarts == 0
                                ? '-'
                                : '${player.bestLegDarts} darts',
                            icon: Icons.timer_rounded,
                            accent: accent,
                          ),
                          _StatTile(
                            label: 'Checkout %',
                            value:
                                '${player.checkoutPercentage.toStringAsFixed(1)}%',
                            icon: Icons.check_circle_outline_rounded,
                            accent: accent,
                          ),
                          _StatTile(
                            label: '180s Hit',
                            value: '${player.count180s}',
                            icon: Icons.whatshot_rounded,
                            accent: AppColors.gold,
                          ),
                          _StatTile(
                            label: '100+ / 140+',
                            value:
                                '${player.count100Plus} / ${player.count140Plus}',
                            icon: Icons.trending_up_rounded,
                            accent: accent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Rivalries & Extremes
                      _SectionTitle(
                        title: 'RIVALRIES & EXTREMES',
                        color: accent,
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        child: Column(
                          children: [
                            _RowStat(
                              label: 'Favourite Opponent',
                              value: _favouriteOpponent,
                            ),
                            const Divider(height: 22, color: Colors.white12),
                            _RowStat(
                              label: 'Bogey Player (Nemesis)',
                              value: _nemesisOpponent,
                            ),
                            const Divider(height: 22, color: Colors.white12),
                            _RowStat(
                              label: 'Biggest Win',
                              value: player.biggestWin,
                            ),
                            const Divider(height: 22, color: Colors.white12),
                            _RowStat(
                              label: 'Worst Loss',
                              value: player.worstLoss,
                            ),
                            const Divider(height: 22, color: Colors.white12),
                            _RowStat(
                              label: 'Longest Win Streak',
                              value: '${player.longestWinStreak} matches',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Trophies & Badges
                      _SectionTitle(title: 'TROPHIES & BADGES', color: accent),
                      const SizedBox(height: 10),
                      GlassCard(
                        child:
                            (player.trophies.isEmpty && player.badges.isEmpty)
                            ? Text(
                                'No trophies or badges unlocked yet — win a competition or clear Academy tasks to earn your first crest!',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 13,
                                ),
                              )
                            : Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ...player.trophies.map(
                                    (t) => _BadgePill(
                                      label: t,
                                      icon: Icons.emoji_events_rounded,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                  ...player.badges.map(
                                    (b) => _BadgePill(
                                      label: b,
                                      icon: Icons.military_tech_rounded,
                                      color: accent,
                                    ),
                                  ),
                                ],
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
    );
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

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.1,
            color: Colors.white.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _RowStat extends StatelessWidget {
  final String label;
  final String value;
  const _RowStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ],
    );
  }
}

class _BadgePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _BadgePill({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
