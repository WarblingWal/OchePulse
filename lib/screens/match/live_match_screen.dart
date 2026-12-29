import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/darts_logic.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/player_avatar.dart';
import '../../models/match_model.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';

class LiveMatchScreen extends StatefulWidget {
  final PlayerModel player1;
  final PlayerModel player2;
  final String gameMode;
  final bool doubleIn;
  final bool doubleOut;
  final int setsToWin;
  final int legsPerSet;
  final int legsToWin;
  final String competitionId;
  final String competitionName;

  const LiveMatchScreen({
    super.key,
    required this.player1,
    required this.player2,
    required this.gameMode,
    required this.doubleIn,
    required this.doubleOut,
    this.setsToWin = 1,
    this.legsPerSet = 1,
    required this.legsToWin,
    this.competitionId = '',
    this.competitionName = 'Friendly Match',
  });

  @override
  State<LiveMatchScreen> createState() => _LiveMatchScreenState();
}

class _LiveMatchScreenState extends State<LiveMatchScreen> {
  final _firebaseService = FirebaseService();

  late String _gameMode;
  late bool _doubleIn;
  late bool _doubleOut;
  late int _setsToWin;
  late int _legsPerSet;
  late int _legsToWin;

  int _p1Sets = 0;
  int _p2Sets = 0;
  int _setNumber = 1;
  int _p1Legs = 0;
  int _p2Legs = 0;
  int _p1TotalLegs = 0;
  int _p2TotalLegs = 0;
  int _legNumber = 1;

  late int _p1Score;
  late int _p2Score;
  int _p1LegDarts = 0;
  int _p2LegDarts = 0;

  bool _p1StartedSet = true;
  bool _p1StartedLeg = true;
  bool _isP1Turn = true;
  String _typedInput = '';

  // Match-wide stats tracking
  int _p1TotalPoints = 0;
  int _p1TotalDarts = 0;
  int _p1BestFinish = 0;
  int _p1BestLeg = 0;
  int _p1C100 = 0;
  int _p1C140 = 0;
  int _p1C180 = 0;
  int _p1CoAttempts = 0;
  int _p1CoHits = 0;
  final Map<String, int> _p1DoublesHit = {};

  int _p2TotalPoints = 0;
  int _p2TotalDarts = 0;
  int _p2BestFinish = 0;
  int _p2BestLeg = 0;
  int _p2C100 = 0;
  int _p2C140 = 0;
  int _p2C180 = 0;
  int _p2CoAttempts = 0;
  int _p2CoHits = 0;
  final Map<String, int> _p2DoublesHit = {};

  // Last throw record for Tap-to-Edit mistake protection
  _ThrowRecord? _lastThrow;
  bool _isSavingMatch = false;
  bool _isDartByDartMode = false;
  int _dartMultiplier = 1; // 1 = Single, 2 = Double, 3 = Treble
  final List<({String label, int points, bool isDouble})> _visitDarts = [];

  int get _startingScore => int.tryParse(_gameMode) ?? 501;

  @override
  void initState() {
    super.initState();
    _gameMode = widget.gameMode;
    _doubleIn = widget.doubleIn;
    _doubleOut = widget.doubleOut;
    _setsToWin = widget.setsToWin;
    _legsPerSet = widget.setsToWin > 1 ? widget.legsPerSet : widget.legsToWin;
    _legsToWin = _legsPerSet;
    _p1Score = _startingScore;
    _p2Score = _startingScore;
  }

  void _onDigitTap(String digit) {
    if (_typedInput.length >= 3) return;
    final next = '$_typedInput$digit';
    final val = int.tryParse(next) ?? 0;
    if (val > 180) return;
    setState(() => _typedInput = next);
  }

  void _onBackspace() {
    if (_typedInput.isEmpty) return;
    setState(() {
      _typedInput = _typedInput.substring(0, _typedInput.length - 1);
    });
  }

  int get _visitPointsSoFar =>
      _visitDarts.fold<int>(0, (sum, d) => sum + d.points);

  void _onDartThrowTap(int baseNumber) {
    if (_visitDarts.length >= 3) return;

    int mult = _dartMultiplier;
    if (baseNumber == 0 || baseNumber == 25) {
      mult = 1; // Miss (0) and Outer Bull (25) are single-only
    } else if (baseNumber == 50) {
      mult = 2; // Inner Bull (50) counts as a finishing double
    }

    final int points = baseNumber == 50 ? 50 : baseNumber * mult;
    final bool isDouble = baseNumber == 50 || (baseNumber > 0 && mult == 2);
    final String label = baseNumber == 0
        ? 'MISS'
        : baseNumber == 50
        ? 'BULL'
        : baseNumber == 25
        ? '25'
        : '${mult == 3 ? 'T' : (mult == 2 ? 'D' : '')}$baseNumber';

    final currentScore = _isP1Turn ? _p1Score : _p2Score;
    final newRemaining = currentScore - (_visitPointsSoFar + points);

    // Check immediate bust on this dart
    final bool illegalDoubleOut =
        _doubleOut && (newRemaining == 1 || newRemaining < 0);
    final bool illegalStraightOut = !_doubleOut && newRemaining < 0;
    final bool missedDoubleOnZero =
        _doubleOut && newRemaining == 0 && !isDouble;

    if (illegalDoubleOut || illegalStraightOut || missedDoubleOnZero) {
      setState(() {
        _visitDarts.clear();
        _dartMultiplier = 1;
      });
      _submitScore(isBust: true);
      return;
    }

    // Check immediate checkout win on this dart
    if (newRemaining == 0) {
      final dartsThrownInVisit = _visitDarts.length + 1;
      setState(() {
        _visitDarts.clear();
        _dartMultiplier = 1;
      });
      _showWinConfirmation(
        checkoutValue: currentScore,
        presetDartsUsed: dartsThrownInVisit,
        presetWinningDouble: baseNumber == 50 ? 'Bull' : label,
      );
      return;
    }

    setState(() {
      _visitDarts.add((label: label, points: points, isDouble: isDouble));
      _dartMultiplier = 1;
    });

    // Auto-submit once 3 darts are entered
    if (_visitDarts.length == 3) {
      final totalVisit = _visitPointsSoFar;
      setState(() {
        _visitDarts.clear();
      });
      _submitScore(overrideValue: totalVisit);
    }
  }

  void _onUndoDart() {
    if (_visitDarts.isEmpty) return;
    setState(() {
      _visitDarts.removeLast();
      _dartMultiplier = 1;
    });
  }

  void _submitScore({int? overrideValue, bool isBust = false}) {
    final int entered = isBust
        ? 0
        : (overrideValue ?? int.tryParse(_typedInput) ?? 0);
    if (entered < 0 || entered > 180) return;

    final currentScore = _isP1Turn ? _p1Score : _p2Score;
    final wasInFinishRange = DartsLogic.canCheckout(
      currentScore,
      doubleOut: _doubleOut,
    );

    // Check bust rules
    final int remainingAfter = currentScore - entered;
    final bool illegalDoubleOut =
        _doubleOut && (remainingAfter == 1 || remainingAfter < 0);
    final bool illegalStraightOut = !_doubleOut && remainingAfter < 0;
    final bool actualBust = isBust || illegalDoubleOut || illegalStraightOut;

    // If remaining becomes 0 via typed score, route to WIN confirmation
    if (!actualBust && remainingAfter == 0) {
      _showWinConfirmation(checkoutValue: currentScore);
      return;
    }

    final int scoredPoints = actualBust ? 0 : entered;

    setState(() {
      _lastThrow = _ThrowRecord(
        isPlayer1: _isP1Turn,
        previousScore: currentScore,
        pointsScored: scoredPoints,
        wasInFinishRange: wasInFinishRange,
      );

      if (_isP1Turn) {
        _p1Score -= scoredPoints;
        _p1LegDarts += 3;
        _p1TotalDarts += 3;
        _p1TotalPoints += scoredPoints;
        if (wasInFinishRange) {
          _p1CoAttempts++;
        }
        if (scoredPoints == 180) {
          _p1C180++;
        } else if (scoredPoints >= 140) {
          _p1C140++;
        } else if (scoredPoints >= 100) {
          _p1C100++;
        }
      } else {
        _p2Score -= scoredPoints;
        _p2LegDarts += 3;
        _p2TotalDarts += 3;
        _p2TotalPoints += scoredPoints;
        if (wasInFinishRange) {
          _p2CoAttempts++;
        }
        if (scoredPoints == 180) {
          _p2C180++;
        } else if (scoredPoints >= 140) {
          _p2C140++;
        } else if (scoredPoints >= 100) {
          _p2C100++;
        }
      }

      _typedInput = '';
      _visitDarts.clear();
      _dartMultiplier = 1;
      _isP1Turn = !_isP1Turn;
    });
  }

  /// Tap-to-edit the immediately preceding throw if a player typed a mistake
  void _editLastThrow() {
    final last = _lastThrow;
    if (last == null) return;

    final controller = TextEditingController(text: '${last.pointsScored}');
    final throwerName = last.isPlayer1
        ? widget.player1.name
        : widget.player2.name;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Edit $throwerName\'s Last Throw'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Corrected 3-Dart Score (0-180)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.neonGreen,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              final corrected = int.tryParse(controller.text.trim());
              if (corrected == null || corrected < 0 || corrected > 180) return;

              final newRemaining = last.previousScore - corrected;
              if (_doubleOut && (newRemaining == 1 || newRemaining < 0)) return;
              if (!_doubleOut && newRemaining < 0) return;

              Navigator.of(ctx).pop();

              setState(() {
                final diff = corrected - last.pointsScored;
                if (last.isPlayer1) {
                  _p1Score = newRemaining;
                  _p1TotalPoints += diff;
                  _adjustMilestoneCount(
                    isP1: true,
                    oldScore: last.pointsScored,
                    newScore: corrected,
                  );
                } else {
                  _p2Score = newRemaining;
                  _p2TotalPoints += diff;
                  _adjustMilestoneCount(
                    isP1: false,
                    oldScore: last.pointsScored,
                    newScore: corrected,
                  );
                }
                _lastThrow = _ThrowRecord(
                  isPlayer1: last.isPlayer1,
                  previousScore: last.previousScore,
                  pointsScored: corrected,
                  wasInFinishRange: last.wasInFinishRange,
                );
              });

              if (newRemaining == 0) {
                _isP1Turn = last.isPlayer1;
                _showWinConfirmation(checkoutValue: last.previousScore);
              }
            },
            child: const Text('Update Score'),
          ),
        ],
      ),
    );
  }

  void _adjustMilestoneCount({
    required bool isP1,
    required int oldScore,
    required int newScore,
  }) {
    if (isP1) {
      if (oldScore == 180) {
        _p1C180--;
      } else if (oldScore >= 140) {
        _p1C140--;
      } else if (oldScore >= 100) {
        _p1C100--;
      }

      if (newScore == 180) {
        _p1C180++;
      } else if (newScore >= 140) {
        _p1C140++;
      } else if (newScore >= 100) {
        _p1C100++;
      }
    } else {
      if (oldScore == 180) {
        _p2C180--;
      } else if (oldScore >= 140) {
        _p2C140--;
      } else if (oldScore >= 100) {
        _p2C100--;
      }

      if (newScore == 180) {
        _p2C180++;
      } else if (newScore >= 140) {
        _p2C140++;
      } else if (newScore >= 100) {
        _p2C100++;
      }
    }
  }

  /// WIN confirmation popup with checkout double picker & Submit button
  void _showWinConfirmation({
    int? checkoutValue,
    int? presetDartsUsed,
    String? presetWinningDouble,
  }) {
    final activeScore = checkoutValue ?? (_isP1Turn ? _p1Score : _p2Score);
    final activeName = _isP1Turn ? widget.player1.name : widget.player2.name;
    final defaultDouble =
        presetWinningDouble ??
        (activeScore <= 40 && activeScore.isEven
            ? 'D${activeScore ~/ 2}'
            : (activeScore == 50 ? 'Bull' : 'D16'));

    String selectedDouble = DartsLogic.commonDoubles.contains(defaultDouble)
        ? defaultDouble
        : 'D16';
    int dartsUsedOnFinish = presetDartsUsed ?? 3;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                  decoration: BoxDecoration(
                    color: AppColors.bgMid.withValues(alpha: 0.94),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    border: Border.all(color: AppColors.neonGreen, width: 1.5),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.emoji_events_rounded,
                          color: AppColors.gold,
                          size: 42,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Confirm $activeName Checkout?',
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Checkout: $activeScore pts',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.neonGreen,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Darts used on checkout visit
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [1, 2, 3].map((d) {
                            final chosen = dartsUsedOnFinish == d;
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: ChoiceChip(
                                label: Text('$d ${d == 1 ? 'Dart' : 'Darts'}'),
                                selected: chosen,
                                selectedColor: AppColors.cyan,
                                labelStyle: TextStyle(
                                  color: chosen ? Colors.black : Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                                onSelected: (_) =>
                                    setModalState(() => dartsUsedOnFinish = d),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),

                        // Winning Double Selector (for Favourite Double stat!)
                        if (_doubleOut) ...[
                          Text(
                            'Winning Double Hit:',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 40,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: DartsLogic.commonDoubles.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, i) {
                                final dbl = DartsLogic.commonDoubles[i];
                                final chosen = selectedDouble == dbl;
                                return ChoiceChip(
                                  label: Text(dbl),
                                  selected: chosen,
                                  selectedColor: AppColors.neonGreen,
                                  labelStyle: TextStyle(
                                    color: chosen ? Colors.black : Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  onSelected: (_) =>
                                      setModalState(() => selectedDouble = dbl),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.white24),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text('Back'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.of(ctx).pop();
                                  _completeLeg(
                                    checkoutScore: activeScore,
                                    dartsUsed: dartsUsedOnFinish,
                                    winningDouble: selectedDouble,
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.neonGreen,
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  'Submit Win',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _completeLeg({
    required int checkoutScore,
    required int dartsUsed,
    required String winningDouble,
  }) async {
    setState(() {
      if (_isP1Turn) {
        _p1Legs++;
        _p1TotalLegs++;
        _p1LegDarts += dartsUsed;
        _p1TotalDarts += dartsUsed;
        _p1TotalPoints += checkoutScore;
        _p1CoAttempts++;
        _p1CoHits++;
        if (checkoutScore > _p1BestFinish) {
          _p1BestFinish = checkoutScore;
        }
        if (_p1BestLeg == 0 || _p1LegDarts < _p1BestLeg) {
          _p1BestLeg = _p1LegDarts;
        }
        if (_doubleOut) {
          _p1DoublesHit[winningDouble] =
              (_p1DoublesHit[winningDouble] ?? 0) + 1;
        }
        if (checkoutScore >= 140) {
          _p1C140++;
        } else if (checkoutScore >= 100) {
          _p1C100++;
        }
      } else {
        _p2Legs++;
        _p2TotalLegs++;
        _p2LegDarts += dartsUsed;
        _p2TotalDarts += dartsUsed;
        _p2TotalPoints += checkoutScore;
        _p2CoAttempts++;
        _p2CoHits++;
        if (checkoutScore > _p2BestFinish) {
          _p2BestFinish = checkoutScore;
        }
        if (_p2BestLeg == 0 || _p2LegDarts < _p2BestLeg) {
          _p2BestLeg = _p2LegDarts;
        }
        if (_doubleOut) {
          _p2DoublesHit[winningDouble] =
              (_p2DoublesHit[winningDouble] ?? 0) + 1;
        }
        if (checkoutScore >= 140) {
          _p2C140++;
        } else if (checkoutScore >= 100) {
          _p2C100++;
        }
      }
      _typedInput = '';
      _lastThrow = null;
    });

    // Check if the current set has been won
    final setWon = _p1Legs >= _legsPerSet || _p2Legs >= _legsPerSet;
    if (setWon) {
      setState(() {
        if (_p1Legs >= _legsPerSet) {
          _p1Sets++;
        } else {
          _p2Sets++;
        }
      });

      // Check if the match has been won
      if (_p1Sets >= _setsToWin || _p2Sets >= _setsToWin) {
        await _finishAndSaveMatch();
        return;
      }

      // Start next set & alternate set starter
      setState(() {
        _setNumber++;
        _p1Legs = 0;
        _p2Legs = 0;
        _legNumber = 1;
        _p1Score = _startingScore;
        _p2Score = _startingScore;
        _p1LegDarts = 0;
        _p2LegDarts = 0;
        _p1StartedSet = !_p1StartedSet;
        _p1StartedLeg = _p1StartedSet;
        _isP1Turn = _p1StartedLeg;
      });
      return;
    }

    // Otherwise start next leg within the current set & alternate starter
    setState(() {
      _legNumber++;
      _p1Score = _startingScore;
      _p2Score = _startingScore;
      _p1LegDarts = 0;
      _p2LegDarts = 0;
      _p1StartedLeg = !_p1StartedLeg;
      _isP1Turn = _p1StartedLeg;
    });
  }

  Future<void> _finishAndSaveMatch() async {
    setState(() => _isSavingMatch = true);
    final p1Avg = _p1TotalDarts == 0
        ? 0.0
        : (_p1TotalPoints / _p1TotalDarts) * 3;
    final p2Avg = _p2TotalDarts == 0
        ? 0.0
        : (_p2TotalPoints / _p2TotalDarts) * 3;
    final winner = _p1Sets >= _setsToWin ? widget.player1 : widget.player2;

    final match = MatchModel(
      id: '',
      competitionId: widget.competitionId,
      competitionName: widget.competitionName,
      gameMode: _gameMode,
      doubleIn: _doubleIn,
      doubleOut: _doubleOut,
      setsToWin: _setsToWin,
      legsPerSet: _legsPerSet,
      legsToWin: _legsToWin,
      playedAt: DateTime.now(),
      player1Id: widget.player1.id,
      player1Name: widget.player1.name,
      player1Sets: _p1Sets,
      player1Legs: _p1TotalLegs,
      player1Avg: p1Avg,
      player1BestFinish: _p1BestFinish,
      player1Darts: _p1TotalDarts,
      player1Points: _p1TotalPoints,
      player1Count100: _p1C100,
      player1Count140: _p1C140,
      player1Count180: _p1C180,
      player1CheckoutAttempts: _p1CoAttempts,
      player1CheckoutsHit: _p1CoHits,
      player1DoublesHit: _p1DoublesHit,
      player1BestLeg: _p1BestLeg,
      player2Id: widget.player2.id,
      player2Name: widget.player2.name,
      player2Sets: _p2Sets,
      player2Legs: _p2TotalLegs,
      player2Avg: p2Avg,
      player2BestFinish: _p2BestFinish,
      player2Darts: _p2TotalDarts,
      player2Points: _p2TotalPoints,
      player2Count100: _p2C100,
      player2Count140: _p2C140,
      player2Count180: _p2C180,
      player2CheckoutAttempts: _p2CoAttempts,
      player2CheckoutsHit: _p2CoHits,
      player2DoublesHit: _p2DoublesHit,
      player2BestLeg: _p2BestLeg,
      winnerId: winner.id,
    );

    try {
      await _firebaseService.recordCompletedMatch(match);
    } catch (_) {}

    if (!mounted) return;
    setState(() => _isSavingMatch = false);

    final scoreSummary = _setsToWin > 1
        ? 'Final Score: $_p1Sets – $_p2Sets Sets ($_p1TotalLegs – $_p2TotalLegs Legs)'
        : 'Final Score: $_p1TotalLegs – $_p2TotalLegs';

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Column(
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: AppColors.gold,
              size: 52,
            ),
            const SizedBox(height: 8),
            Text(
              '${winner.name} Wins!',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              scoreSummary,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.neonGreen,
              ),
            ),
            const SizedBox(height: 12),
            Text('${widget.player1.name}: ${p1Avg.toStringAsFixed(1)} avg'),
            Text('${widget.player2.name}: ${p2Avg.toStringAsFixed(1)} avg'),
            const SizedBox(height: 12),
            Text(
              'Match saved & live stats synced to all phones!',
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
                backgroundColor: AppColors.neonGreen,
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text(
                'Done',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openTopMenuSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            decoration: BoxDecoration(
              color: AppColors.bgMid.withValues(alpha: 0.94),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              border: Border.all(color: Colors.white12),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Match Options',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(
                      Icons.swap_horiz_rounded,
                      color: AppColors.cyan,
                    ),
                    title: Text(
                      'Toggle Double Out (Currently ${_doubleOut ? 'ON' : 'OFF'})',
                    ),
                    onTap: () {
                      setState(() => _doubleOut = !_doubleOut);
                      Navigator.of(ctx).pop();
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.cancel_rounded,
                      color: AppColors.crimson,
                    ),
                    title: const Text(
                      'Cancel / End Match Early',
                      style: TextStyle(
                        color: AppColors.crimson,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activePlayer = _isP1Turn ? widget.player1 : widget.player2;
    final activeAccent = Color(activePlayer.colorValue);
    final activeScore = _isP1Turn ? _p1Score : _p2Score;
    final inFinishRange = activeScore <= 170;
    final effectiveDartMode = inFinishRange && _isDartByDartMode;
    final liveRemaining = effectiveDartMode
        ? (activeScore - _visitPointsSoFar)
        : activeScore;
    final activeRoute = DartsLogic.getCheckoutRoute(
      liveRemaining,
      doubleOut: _doubleOut,
    );
    final canWinNow = DartsLogic.canCheckout(
      activeScore,
      doubleOut: _doubleOut,
    );
    final showBustButton = activeScore < 180;

    final p1Route = DartsLogic.getCheckoutRoute(
      _p1Score,
      doubleOut: _doubleOut,
    );
    final p2Route = DartsLogic.getCheckoutRoute(
      _p2Score,
      doubleOut: _doubleOut,
    );

    return Scaffold(
      body: GlassBackground(
        accentGlow: activeAccent,
        child: SafeArea(
          child: _isSavingMatch
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.neonGreen),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    children: [
                      // 1. Minimised Non-Intrusive Top Floating Pill
                      Center(
                        child: GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          borderRadius: 20,
                          borderColor: activeAccent.withValues(alpha: 0.4),
                          onTap: _openTopMenuSheet,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _setsToWin > 1
                                    ? '$_gameMode • ${_doubleOut ? 'DO' : 'SO'} • Set $_setNumber/$_setsToWin • Leg $_legNumber/$_legsPerSet'
                                    : '$_gameMode • ${_doubleOut ? 'DO' : 'SO'} • Leg $_legNumber (First to $_legsToWin)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.tune_rounded,
                                size: 15,
                                color: activeAccent,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // 2. Huge Active Player Name & Score Hero Section
                      GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        borderColor: activeAccent.withValues(alpha: 0.6),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                PlayerAvatar(
                                  name: activePlayer.name,
                                  photoUrl: activePlayer.photoUrl,
                                  accentColor: activeAccent,
                                  radius: 18,
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    activePlayer.name.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 22,
                                      letterSpacing: 1.5,
                                      fontWeight: FontWeight.w900,
                                      color: activeAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '$liveRemaining',
                              style: const TextStyle(
                                fontSize: 60,
                                height: 1.05,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (activeRoute != null)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: activeAccent.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Checkout: $activeRoute',
                                  style: TextStyle(
                                    color: activeAccent,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            if (inFinishRange) ...[
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _ModeChip(
                                    label: 'Visit Total',
                                    selected: !_isDartByDartMode,
                                    accent: activeAccent,
                                    onTap: () => setState(() {
                                      _isDartByDartMode = false;
                                      _visitDarts.clear();
                                      _dartMultiplier = 1;
                                    }),
                                  ),
                                  const SizedBox(width: 8),
                                  _ModeChip(
                                    label: 'Dart-by-Dart',
                                    selected: _isDartByDartMode,
                                    accent: activeAccent,
                                    onTap: () => setState(() {
                                      _isDartByDartMode = true;
                                      _typedInput = '';
                                    }),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // 3. Typed Input Display + Contextual WIN & BUST/NO SCORE Buttons
                      Row(
                        children: [
                          if (showBustButton)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: () => _submitScore(isBust: true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.crimson
                                          .withValues(alpha: 0.25),
                                      foregroundColor: AppColors.crimson,
                                      side: const BorderSide(
                                        color: AppColors.crimson,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text(
                                      'BUST / 0',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Expanded(
                            flex: 2,
                            child: Container(
                              height: 48,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: activeAccent.withValues(alpha: 0.5),
                                ),
                              ),
                              child: effectiveDartMode
                                  ? Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: [
                                        for (int i = 0; i < 3; i++)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: i < _visitDarts.length
                                                  ? activeAccent.withValues(
                                                      alpha: 0.25,
                                                    )
                                                  : Colors.white.withValues(
                                                      alpha: 0.06,
                                                    ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              i < _visitDarts.length
                                                  ? _visitDarts[i].label
                                                  : 'D${i + 1}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                                color: i < _visitDarts.length
                                                    ? activeAccent
                                                    : Colors.white38,
                                              ),
                                            ),
                                          ),
                                      ],
                                    )
                                  : Text(
                                      _typedInput.isEmpty
                                          ? 'Enter 3-dart total'
                                          : _typedInput,
                                      style: TextStyle(
                                        fontSize: _typedInput.isEmpty ? 14 : 24,
                                        fontWeight: FontWeight.w800,
                                        color: _typedInput.isEmpty
                                            ? Colors.white38
                                            : Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                          if (canWinNow)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: () => _showWinConfirmation(),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.neonGreen,
                                      foregroundColor: Colors.black,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text(
                                      'WIN',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // 4. Compact Number Keypad OR Dart-by-Dart Board Keypad
                      Expanded(
                        child: effectiveDartMode
                            ? _buildDartByDartKeypad(activeAccent)
                            : Column(
                                children: [
                                  _buildKeypadRow([
                                    '1',
                                    '2',
                                    '3',
                                  ], activeAccent),
                                  const SizedBox(height: 6),
                                  _buildKeypadRow([
                                    '4',
                                    '5',
                                    '6',
                                  ], activeAccent),
                                  const SizedBox(height: 6),
                                  _buildKeypadRow([
                                    '7',
                                    '8',
                                    '9',
                                  ], activeAccent),
                                  const SizedBox(height: 6),
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _KeypadButton(
                                            label: '⌫',
                                            color: Colors.white12,
                                            onTap: _onBackspace,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: _KeypadButton(
                                            label: '0',
                                            color: Colors.white.withValues(
                                              alpha: 0.08,
                                            ),
                                            onTap: () => _onDigitTap('0'),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: _KeypadButton(
                                            label: 'SUBMIT',
                                            color: activeAccent,
                                            textColor: Colors.black,
                                            onTap: () {
                                              if (_typedInput.isNotEmpty) {
                                                _submitScore();
                                              }
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 10),

                      // 5. Bottom Dual-Player Live Dock (Tap-to-Edit previous throw)
                      Row(
                        children: [
                          Expanded(
                            child: _BottomPlayerTile(
                              player: widget.player1,
                              score: _p1Score,
                              sets: _p1Sets,
                              showSets: _setsToWin > 1,
                              legs: _p1Legs,
                              darts: _p1LegDarts,
                              route: p1Route,
                              isActive: _isP1Turn,
                              canEditLast:
                                  _lastThrow != null && _lastThrow!.isPlayer1,
                              onEditLast: _editLastThrow,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _BottomPlayerTile(
                              player: widget.player2,
                              score: _p2Score,
                              sets: _p2Sets,
                              showSets: _setsToWin > 1,
                              legs: _p2Legs,
                              darts: _p2LegDarts,
                              route: p2Route,
                              isActive: !_isP1Turn,
                              canEditLast:
                                  _lastThrow != null && !_lastThrow!.isPlayer1,
                              onEditLast: _editLastThrow,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> digits, Color accent) {
    return Expanded(
      child: Row(
        children: digits.map((d) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: d == digits.last ? 0 : 6),
              child: _KeypadButton(
                label: d,
                color: Colors.white.withValues(alpha: 0.08),
                onTap: () => _onDigitTap(d),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDartByDartKeypad(Color accent) {
    final rows = <List<int>>[
      [1, 2, 3, 4, 5],
      [6, 7, 8, 9, 10],
      [11, 12, 13, 14, 15],
      [16, 17, 18, 19, 20],
    ];

    return Column(
      children: [
        // Multiplier bar: SINGLE / DOUBLE / TREBLE
        Row(
          children: [
            _MultiplierTab(
              label: 'SINGLE',
              selected: _dartMultiplier == 1,
              color: accent,
              onTap: () => setState(() => _dartMultiplier = 1),
            ),
            const SizedBox(width: 6),
            _MultiplierTab(
              label: 'DOUBLE',
              selected: _dartMultiplier == 2,
              color: AppColors.cyan,
              onTap: () => setState(() => _dartMultiplier = 2),
            ),
            const SizedBox(width: 6),
            _MultiplierTab(
              label: 'TREBLE',
              selected: _dartMultiplier == 3,
              color: AppColors.gold,
              onTap: () => setState(() => _dartMultiplier = 3),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // 1 - 20 Number Grid
        for (final row in rows) ...[
          Expanded(
            child: Row(
              children: row.map((n) {
                final prefix = _dartMultiplier == 3
                    ? 'T'
                    : (_dartMultiplier == 2 ? 'D' : '');
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: n == row.last ? 0 : 5),
                    child: _DartPadButton(
                      label: '$prefix$n',
                      color: _dartMultiplier == 3
                          ? AppColors.gold.withValues(alpha: 0.16)
                          : (_dartMultiplier == 2
                                ? AppColors.cyan.withValues(alpha: 0.16)
                                : Colors.white.withValues(alpha: 0.08)),
                      onTap: () => _onDartThrowTap(n),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 5),
        ],

        // Bottom Specials Row: 25, BULL, MISS, UNDO
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _DartPadButton(
                  label: '25',
                  color: Colors.white.withValues(alpha: 0.12),
                  onTap: () => _onDartThrowTap(25),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: _DartPadButton(
                  label: 'BULL',
                  color: AppColors.crimson.withValues(alpha: 0.25),
                  textColor: AppColors.crimson,
                  onTap: () => _onDartThrowTap(50),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: _DartPadButton(
                  label: 'MISS',
                  color: Colors.white12,
                  textColor: Colors.white70,
                  onTap: () => _onDartThrowTap(0),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: _DartPadButton(
                  label: 'UNDO',
                  color: Colors.white12,
                  textColor: AppColors.gold,
                  onTap: _onUndoDart,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? accent : Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? accent : Colors.white12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.black : Colors.white70,
          ),
        ),
      ),
    );
  }
}

class _MultiplierTab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _MultiplierTab({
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
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? color : Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? color : Colors.white12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: selected ? Colors.black : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}

class _DartPadButton extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  const _DartPadButton({
    required this.label,
    required this.color,
    this.textColor = Colors.white,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  const _KeypadButton({
    required this.label,
    required this.color,
    this.textColor = Colors.white,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: label == 'SUBMIT' ? 14 : 22,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomPlayerTile extends StatelessWidget {
  final PlayerModel player;
  final int score;
  final int sets;
  final bool showSets;
  final int legs;
  final int darts;
  final String? route;
  final bool isActive;
  final bool canEditLast;
  final VoidCallback onEditLast;

  const _BottomPlayerTile({
    required this.player,
    required this.score,
    this.sets = 0,
    this.showSets = false,
    required this.legs,
    required this.darts,
    required this.route,
    required this.isActive,
    required this.canEditLast,
    required this.onEditLast,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Color(player.colorValue);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderRadius: 18,
      borderColor: isActive ? accent : Colors.white12,
      onTap: canEditLast ? onEditLast : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: isActive ? accent : Colors.white70,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  showSets ? 'S:$sets  L:$legs' : 'Legs: $legs',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$score',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$darts darts',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                  if (route != null)
                    Text(
                      route!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    )
                  else if (canEditLast)
                    Text(
                      'Tap to edit last',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.gold.withValues(alpha: 0.9),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThrowRecord {
  final bool isPlayer1;
  final int previousScore;
  final int pointsScored;
  final bool wasInFinishRange;

  const _ThrowRecord({
    required this.isPlayer1,
    required this.previousScore,
    required this.pointsScored,
    required this.wasInFinishRange,
  });
}
