import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/player_avatar.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';
import 'player_detail_screen.dart';
import 'player_edit_sheet.dart';

class PlayersScreen extends StatelessWidget {
  const PlayersScreen({super.key});

  void _openCreateSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PlayerEditSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return StreamBuilder<List<PlayerModel>>(
      stream: firebaseService.watchPlayers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.neonGreen),
          );
        }

        final players = snapshot.data ?? [];

        return Column(
          children: [
            // Header Action Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${players.length} ${players.length == 1 ? 'Player' : 'Players'} Registered',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  borderRadius: 20,
                  borderColor: AppColors.neonGreen.withValues(alpha: 0.5),
                  onTap: () => _openCreateSheet(context),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.person_add_rounded,
                        size: 18,
                        color: AppColors.neonGreen,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Add Player',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.neonGreen,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Empty State or Player Cards List
            Expanded(
              child: players.isEmpty
                  ? GlassCard(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.groups_rounded,
                              size: 56,
                              color: AppColors.neonGreen,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'No Players Yet',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap "Add Player" above to create your 4 family league profiles with custom photos, taglines, and colours!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: players.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final player = players[index];
                        final accent = Color(player.colorValue);

                        return GlassCard(
                          borderColor: accent.withValues(alpha: 0.35),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PlayerDetailScreen(
                                  player: player,
                                  allPlayers: players,
                                ),
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              PlayerAvatar(
                                name: player.name,
                                photoUrl: player.photoUrl,
                                accentColor: accent,
                                radius: 28,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      player.name,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      player.tagline,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.white.withValues(
                                          alpha: 0.65,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        _MiniChip(
                                          label:
                                              'Avg ${player.threeDartAverage.toStringAsFixed(1)}',
                                          color: accent,
                                        ),
                                        const SizedBox(width: 8),
                                        _MiniChip(
                                          label:
                                              '${player.matchesWon}W - ${player.matchesPlayed - player.matchesWon}L',
                                          color: Colors.white70,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: accent),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final Color color;
  const _MiniChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
