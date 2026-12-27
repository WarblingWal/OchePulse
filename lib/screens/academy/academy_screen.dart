import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/player_avatar.dart';
import '../../models/academy_task_model.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';
import 'academy_drill_screen.dart';

class AcademyScreen extends StatefulWidget {
  const AcademyScreen({super.key});

  @override
  State<AcademyScreen> createState() => _AcademyScreenState();
}

class _AcademyScreenState extends State<AcademyScreen> {
  final _firebaseService = FirebaseService();
  String? _selectedPlayerId;
  int _selectedTier = 0; // 0: Beginner, 1: Intermediate, 2: Expert

  List<AcademyTask> get _currentTierTasks {
    if (_selectedTier == 0) {
      return AcademyTask.beginnerTasks;
    }
    if (_selectedTier == 1) {
      return AcademyTask.intermediateTasks;
    }
    return AcademyTask.expertTasks;
  }

  String get _currentTierLabel {
    if (_selectedTier == 0) {
      return 'Beginner';
    }
    if (_selectedTier == 1) {
      return 'Intermediate';
    }
    return 'Expert';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PlayerModel>>(
      stream: _firebaseService.watchPlayers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.neonGreen),
          );
        }

        final players = snapshot.data ?? [];
        if (players.isEmpty) {
          return GlassCard(
            child: Center(
              child: Text(
                'Add your family profiles in the Players tab first to start the 90-Task Darts Academy!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              ),
            ),
          );
        }

        final activePlayer = players.firstWhere(
          (p) => p.id == _selectedPlayerId,
          orElse: () => players.first,
        );
        final accent = Color(activePlayer.colorValue);
        final tasks = _currentTierTasks;
        final completedInTier = tasks
            .where((t) => activePlayer.academyPBs.containsKey(t.id))
            .length;

        return Column(
          children: [
            // 1. Active Practice Player Selector Strip
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: players.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final p = players[i];
                  final selected = p.id == activePlayer.id;
                  final pColor = Color(p.colorValue);

                  return GestureDetector(
                    onTap: () => setState(() => _selectedPlayerId = p.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? pColor.withValues(alpha: 0.22)
                            : Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: selected ? pColor : Colors.white12,
                          width: selected ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          PlayerAvatar(
                            name: p.name,
                            photoUrl: p.photoUrl,
                            accentColor: pColor,
                            radius: 15,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            p.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: selected ? pColor : Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // 2. Tier Tabs (Beginner 30 / Intermediate 30 / Expert 30)
            Row(
              children: [
                _TierTab(
                  label: 'Beginner',
                  selected: _selectedTier == 0,
                  color: AppColors.neonGreen,
                  onTap: () => setState(() => _selectedTier = 0),
                ),
                const SizedBox(width: 8),
                _TierTab(
                  label: 'Intermediate',
                  selected: _selectedTier == 1,
                  color: AppColors.cyan,
                  onTap: () => setState(() => _selectedTier = 1),
                ),
                const SizedBox(width: 8),
                _TierTab(
                  label: 'Expert',
                  selected: _selectedTier == 2,
                  color: AppColors.gold,
                  onTap: () => setState(() => _selectedTier = 2),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 3. Tier Progress Bar Card
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              borderRadius: 18,
              borderColor: accent.withValues(alpha: 0.4),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$_currentTierLabel Tier Progress',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '$completedInTier / ${tasks.length} Completed',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: tasks.isEmpty ? 0 : completedInTier / tasks.length,
                      minHeight: 8,
                      backgroundColor: Colors.white12,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 4. 30 Tasks Roadmap List (Sequential Unlocking starting at Task #1)
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: tasks.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final task = tasks[index];
                  final pbDarts = activePlayer.academyPBs[task.id];
                  final isDone = pbDarts != null;

                  final allTasks = AcademyTask.all90Tasks;
                  final globalIdx = allTasks.indexWhere((t) => t.id == task.id);
                  final prevTask = globalIdx > 0
                      ? allTasks[globalIdx - 1]
                      : null;
                  final isUnlocked =
                      globalIdx <= 0 ||
                      activePlayer.academyPBs.containsKey(prevTask!.id);

                  return Opacity(
                    opacity: isUnlocked ? 1.0 : 0.52,
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      borderRadius: 18,
                      borderColor: isDone
                          ? accent.withValues(alpha: 0.5)
                          : (isUnlocked
                                ? accent.withValues(alpha: 0.25)
                                : Colors.white12),
                      onTap: () {
                        if (!isUnlocked) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Complete Task #${prevTask.number} (${prevTask.title}) first to unlock this drill!',
                              ),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AcademyDrillScreen(
                              player: activePlayer,
                              task: task,
                            ),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isDone
                                  ? accent
                                  : Colors.white.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: isDone
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.black,
                                    size: 20,
                                  )
                                : !isUnlocked
                                ? const Icon(
                                    Icons.lock_rounded,
                                    color: Colors.white54,
                                    size: 18,
                                  )
                                : Text(
                                    '${task.number}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  task.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.65),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (isDone)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'PB: $pbDarts',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.gold,
                                ),
                              ),
                            )
                          else if (!isUnlocked)
                            const Icon(
                              Icons.lock_outline_rounded,
                              color: Colors.white38,
                              size: 20,
                            )
                          else
                            Icon(
                              Icons.play_circle_outline_rounded,
                              color: accent,
                            ),
                        ],
                      ),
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

class _TierTab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TierTab({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? color : Colors.white12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: selected ? color : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}
