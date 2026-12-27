import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/academy_task_model.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';

class AcademyDrillScreen extends StatefulWidget {
  final PlayerModel player;
  final AcademyTask task;

  const AcademyDrillScreen({
    super.key,
    required this.player,
    required this.task,
  });

  @override
  State<AcademyDrillScreen> createState() => _AcademyDrillScreenState();
}

class _AcademyDrillScreenState extends State<AcademyDrillScreen> {
  final _firebaseService = FirebaseService();

  int _dartsThrown = 0;
  int _sequentialIndex = 0;
  int _hitsAchieved = 0;
  final Set<String> _clearedTargets = {};
  bool _isSaving = false;

  Color get _accent => Color(widget.player.colorValue);

  int get _previousBest => widget.player.academyPBs[widget.task.id] ?? 0;

  void _logSequentialVisit(int hits) {
    final totalTargets = widget.task.targets.length;
    setState(() {
      _dartsThrown += 3;
      _sequentialIndex = (_sequentialIndex + hits).clamp(0, totalTargets);
    });

    if (_sequentialIndex >= totalTargets) {
      _finishDrill();
    }
  }

  void _logVisitHits(int hits) {
    setState(() {
      _dartsThrown += 3;
      _hitsAchieved = (_hitsAchieved + hits).clamp(0, widget.task.targetCount);
    });

    if (_hitsAchieved >= widget.task.targetCount) {
      _finishDrill();
    }
  }

  void _togglePoolTarget(String target) {
    setState(() {
      if (_clearedTargets.contains(target)) {
        _clearedTargets.remove(target);
      } else {
        _clearedTargets.add(target);
      }
    });

    if (_clearedTargets.length >= widget.task.targets.length) {
      if (_dartsThrown == 0) {
        _dartsThrown = 3;
      }
      _finishDrill();
    }
  }

  void _logPoolVisit() {
    setState(() => _dartsThrown += 3);
  }

  Future<void> _finishDrill() async {
    final limit = widget.task.maxDartsAllowed;
    final passed = limit == 0 || _dartsThrown <= limit;

    if (!passed) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.bgMid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text('Over Dart Limit!'),
          content: Text(
            'You finished in $_dartsThrown darts, but this task requires $limit darts or fewer. Give it another go!',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() {
                  _dartsThrown = 0;
                  _sequentialIndex = 0;
                  _hitsAchieved = 0;
                  _clearedTargets.clear();
                });
              },
              child: const Text('Retry Task'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final isNewPB = _previousBest == 0 || _dartsThrown < _previousBest;

    try {
      await _firebaseService.recordAcademyCompletion(
        playerId: widget.player.id,
        task: widget.task,
        dartsThrown: _dartsThrown,
      );
    } catch (_) {}

    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Column(
          children: [
            const Icon(Icons.verified_rounded, color: AppColors.gold, size: 52),
            const SizedBox(height: 8),
            const Text(
              'Task Completed!',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Total Darts: $_dartsThrown',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _accent,
              ),
            ),
            if (isNewPB) ...[
              const SizedBox(height: 6),
              const Text(
                'NEW PERSONAL BEST!',
                style: TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'Saved to ${widget.player.name}\'s Academy record!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text(
                'Back to Academy',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;

    return Scaffold(
      body: GlassBackground(
        accentGlow: _accent,
        child: SafeArea(
          child: _isSaving
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.neonGreen),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Bar
                      Row(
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
                                  '${task.tier.toUpperCase()} • TASK #${task.number}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.8,
                                    fontWeight: FontWeight.w800,
                                    color: _accent,
                                  ),
                                ),
                                Text(
                                  task.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                      const SizedBox(height: 14),

                      // Instructions & Darts Counter Card
                      GlassCard(
                        borderColor: _accent.withValues(alpha: 0.45),
                        child: Column(
                          children: [
                            Text(
                              task.description,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _CounterMetric(
                                  label: 'DARTS THROWN',
                                  value: '$_dartsThrown',
                                  color: _accent,
                                ),
                                _CounterMetric(
                                  label: 'PERSONAL BEST',
                                  value: _previousBest == 0
                                      ? '-'
                                      : '$_previousBest darts',
                                  color: AppColors.gold,
                                ),
                                if (task.maxDartsAllowed > 0)
                                  _CounterMetric(
                                    label: 'TARGET LIMIT',
                                    value: '<= ${task.maxDartsAllowed}',
                                    color: AppColors.cyan,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Interactive Drill Controls
                      Expanded(child: _buildDrillBody()),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildDrillBody() {
    final task = widget.task;

    if (task.type == AcademyDrillType.sequential) {
      final currentTarget = _sequentialIndex < task.targets.length
          ? task.targets[_sequentialIndex]
          : 'DONE';

      return Column(
        children: [
          GlassCard(
            borderColor: _accent,
            child: Column(
              children: [
                Text(
                  'CURRENT TARGET (${_sequentialIndex + 1} of ${task.targets.length})',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                    color: _accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  currentTarget,
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: List.generate(task.targets.length, (i) {
                    final hit = i < _sequentialIndex;
                    final isCurrent = i == _sequentialIndex;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: hit
                            ? _accent
                            : (isCurrent
                                  ? _accent.withValues(alpha: 0.25)
                                  : Colors.white.withValues(alpha: 0.06)),
                        borderRadius: BorderRadius.circular(8),
                        border: isCurrent
                            ? Border.all(color: _accent, width: 1.5)
                            : null,
                      ),
                      child: Text(
                        task.targets[i],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: hit ? Colors.black : Colors.white,
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const Spacer(),
          Text(
            'How many targets did you hit in this 3-dart visit?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [0, 1, 2, 3].map((hits) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: hits == 3 ? 0 : 8),
                  child: SizedBox(
                    height: 62,
                    child: ElevatedButton(
                      onPressed: () => _logSequentialVisit(hits),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: hits == 0
                            ? Colors.white.withValues(alpha: 0.1)
                            : _accent,
                        foregroundColor: hits == 0
                            ? Colors.white
                            : Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        '$hits',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    if (task.type == AcademyDrillType.targetPool) {
      return Column(
        children: [
          Text(
            'Tap each number as you hit it (${_clearedTargets.length}/${task.targets.length} cleared):',
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: task.targets.map((target) {
                  final cleared = _clearedTargets.contains(target);
                  return GestureDetector(
                    onTap: () => _togglePoolTarget(target),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 68,
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: cleared
                            ? Colors.white.withValues(alpha: 0.05)
                            : _accent.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: cleared ? Colors.white12 : _accent,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        target,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          decoration: cleared
                              ? TextDecoration.lineThrough
                              : null,
                          color: cleared ? Colors.white30 : Colors.white,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _logPoolVisit,
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text(
                'Log 3 Darts Thrown (+3)',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Visit Hits Drill
    return Column(
      children: [
        GlassCard(
          borderColor: _accent,
          child: Column(
            children: [
              Text(
                'PROGRESS',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w800,
                  color: _accent,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$_hitsAchieved / ${task.targetCount}',
                style: const TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Text(
          'How many hits did you score in this 3-dart visit?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [0, 1, 2, 3].map((hits) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: hits == 3 ? 0 : 8),
                child: SizedBox(
                  height: 62,
                  child: ElevatedButton(
                    onPressed: () => _logVisitHits(hits),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: hits == 0
                          ? Colors.white.withValues(alpha: 0.1)
                          : _accent,
                      foregroundColor: hits == 0 ? Colors.white : Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      '$hits',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _CounterMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CounterMetric({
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
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}
