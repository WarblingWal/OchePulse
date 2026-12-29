import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/competition_model.dart';
import '../../models/group_model.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';
import 'competition_detail_screen.dart';

class CompeteScreen extends StatelessWidget {
  const CompeteScreen({super.key});

  void _openNewCompSheet(BuildContext context, List<PlayerModel> players) {
    if (players.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least 2 players in the Players tab first!'),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreateCompetitionSheet(allPlayers: players),
    );
  }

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
            final players = playerSnap.data ?? [];

            return StreamBuilder<List<CompetitionModel>>(
              stream: firebaseService.watchCompetitions(),
              builder: (context, compSnap) {
                if (compSnap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.gold),
                  );
                }

                final comps = compSnap.data ?? [];

                return Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${comps.length} ${comps.length == 1 ? 'Tournament' : 'Tournaments'}',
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
                          borderColor: AppColors.gold.withValues(alpha: 0.5),
                          onTap: () => _openNewCompSheet(context, players),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: AppColors.gold,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'New Comp',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.gold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: comps.isEmpty
                          ? GlassCard(
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.emoji_events_rounded,
                                      size: 54,
                                      color: AppColors.gold,
                                    ),
                                    const SizedBox(height: 14),
                                    const Text(
                                      'Start a Family Competition',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Create a League Season, 4-Player Knockout Cup, Winner Stays On, Round Robin, or Head-to-Head series.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.65,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.only(bottom: 24),
                              itemCount: comps.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final comp = comps[index];
                                final completedFixtures = comp.fixtures
                                    .where((f) => f.completed)
                                    .length;

                                return GestureDetector(
                                  onLongPress: !isAdmin
                                      ? null
                                      : () async {
                                          final confirmed = await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              backgroundColor: AppColors.bgMid,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              title: Text(
                                                'Delete "${comp.name}"?',
                                              ),
                                              content: const Text(
                                                'This will permanently remove this competition from your group.',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.of(ctx)
                                                          .pop(false),
                                                  child: const Text('Cancel'),
                                                ),
                                                ElevatedButton(
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                        backgroundColor:
                                                            AppColors.crimson,
                                                        foregroundColor:
                                                            Colors.white,
                                                      ),
                                                  onPressed: () =>
                                                      Navigator.of(ctx)
                                                          .pop(true),
                                                  child: const Text('Delete'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (confirmed == true) {
                                            await firebaseService
                                                .deleteCompetition(comp.id);
                                          }
                                        },
                                  child: GlassCard(
                                    borderColor: comp.isCompleted
                                        ? AppColors.gold.withValues(alpha: 0.45)
                                        : AppColors.neonGreen.withValues(
                                            alpha: 0.35,
                                          ),
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              CompetitionDetailScreen(
                                                competition: comp,
                                                allPlayers: players,
                                              ),
                                        ),
                                      );
                                    },
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.gold
                                                    .withValues(alpha: 0.18),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                '${comp.format.toUpperCase()} • ${comp.gameMode}',
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors.gold,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              comp.isCompleted
                                                  ? 'CHAMPION: ${comp.championName}'
                                                  : '$completedFixtures/${comp.fixtures.length} Matches',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: comp.isCompleted
                                                    ? AppColors.gold
                                                    : AppColors.neonGreen,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                comp.name,
                                                style: const TextStyle(
                                                  fontSize: 19,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              color: AppColors.gold,
                                            ),
                                          ],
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
          },
        );
      },
    );
  }
}

class _CreateCompetitionSheet extends StatefulWidget {
  final List<PlayerModel> allPlayers;
  const _CreateCompetitionSheet({required this.allPlayers});

  @override
  State<_CreateCompetitionSheet> createState() =>
      _CreateCompetitionSheetState();
}

class _CreateCompetitionSheetState extends State<_CreateCompetitionSheet> {
  final _firebaseService = FirebaseService();
  final _nameController = TextEditingController();

  String _format = 'League';
  String _gameMode = '501';
  bool _doubleOut = true;
  bool _useSets = true;
  int _setsToWin = 2;
  int _legsPerSet = 2;
  int _legsToWin = 2;
  late Set<String> _selectedPlayerIds;
  bool _isCreating = false;

  final List<String> _formats = const [
    'League',
    'Knockout',
    'Winner Stays On',
    'Round Robin',
    'Head to Head',
  ];

  @override
  void initState() {
    super.initState();
    _selectedPlayerIds = widget.allPlayers.map((p) => p.id).toSet();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createComp() async {
    final chosenPlayers = widget.allPlayers
        .where((p) => _selectedPlayerIds.contains(p.id))
        .toList();

    if (chosenPlayers.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least 2 players!')),
      );
      return;
    }

    final title = _nameController.text.trim().isEmpty
        ? 'Family $_format'
        : _nameController.text.trim();
    final effectiveSetsToWin = _useSets ? _setsToWin : 1;
    final effectiveLegsPerSet = _useSets ? _legsPerSet : _legsToWin;

    setState(() => _isCreating = true);
    try {
      await _firebaseService.createCompetition(
        name: title,
        format: _format,
        gameMode: _gameMode,
        doubleOut: _doubleOut,
        setsToWin: effectiveSetsToWin,
        legsPerSet: effectiveLegsPerSet,
        legsToWin: effectiveLegsPerSet,
        participants: chosenPlayers,
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
            decoration: BoxDecoration(
              color: AppColors.bgMid.withValues(alpha: 0.94),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.45),
                width: 1.4,
              ),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Center(
                      child: Text(
                        'New Competition',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText:
                            'Competition Name (e.g. Winter Premier League)',
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.06),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Format',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _formats.map((fmt) {
                        final selected = _format == fmt;
                        return ChoiceChip(
                          label: Text(fmt),
                          selected: selected,
                          selectedColor: AppColors.gold,
                          labelStyle: TextStyle(
                            color: selected ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                          onSelected: (_) => setState(() {
                            _format = fmt;
                            if (fmt == 'League') {
                              _useSets = true;
                              _setsToWin = 2;
                              _legsPerSet = 2;
                            }
                          }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        _format == 'League'
                            ? 'Double round-robin: everyone plays everyone twice (home & away). Defaults to Best of 3 Sets (First to 2 Sets, 2 Legs/Set). 2 pts per win, tie-breaker by leg difference.'
                            : _format == 'Knockout'
                            ? 'Sudden-death bracket! Players are drawn into Semi-Finals and winners advance to the Grand Final.'
                            : _format == 'Winner Stays On'
                            ? 'King of the Oche: the match winner stays on the board while the next challenger rotates in automatically.'
                            : _format == 'Round Robin'
                            ? 'Quick single-night tournament: every player faces every other player once.'
                            : 'Direct Best-of-X series between two players.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        DropdownButton<String>(
                          value: _gameMode,
                          dropdownColor: AppColors.bgMid,
                          items: ['501', '301', '101']
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m,
                                  child: Text('$m Start'),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _gameMode = v);
                            }
                          },
                        ),
                        FilterChip(
                          label: const Text('Double Out'),
                          selected: _doubleOut,
                          selectedColor: AppColors.neonGreen,
                          labelStyle: TextStyle(
                            color: _doubleOut ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (v) => setState(() => _doubleOut = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Sets & Legs'),
                          selected: _useSets,
                          selectedColor: AppColors.gold,
                          labelStyle: TextStyle(
                            color: _useSets ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setState(() => _useSets = true),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Legs Only'),
                          selected: !_useSets,
                          selectedColor: AppColors.cyan,
                          labelStyle: TextStyle(
                            color: !_useSets ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setState(() => _useSets = false),
                        ),
                        const Spacer(),
                        if (_useSets) ...[
                          DropdownButton<int>(
                            value: _setsToWin,
                            dropdownColor: AppColors.bgMid,
                            underline: const SizedBox(),
                            items: [1, 2, 3, 4, 5]
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(
                                      '$s ${s == 1 ? 'Set' : 'Sets'}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.gold,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _setsToWin = v);
                              }
                            },
                          ),
                          const SizedBox(width: 6),
                          DropdownButton<int>(
                            value: _legsPerSet,
                            dropdownColor: AppColors.bgMid,
                            underline: const SizedBox(),
                            items: [1, 2, 3, 4, 5]
                                .map(
                                  (l) => DropdownMenuItem(
                                    value: l,
                                    child: Text(
                                      '$l ${l == 1 ? 'Leg' : 'Legs'}/Set',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.neonGreen,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _legsPerSet = v);
                              }
                            },
                          ),
                        ] else
                          DropdownButton<int>(
                            value: _legsToWin,
                            dropdownColor: AppColors.bgMid,
                            underline: const SizedBox(),
                            items: [1, 2, 3, 4, 5]
                                .map(
                                  (l) => DropdownMenuItem(
                                    value: l,
                                    child: Text(
                                      'First to $l ${l == 1 ? 'Leg' : 'Legs'}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.neonGreen,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _legsToWin = v);
                              }
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Players Entered',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.allPlayers.map((p) {
                        final entered = _selectedPlayerIds.contains(p.id);
                        return FilterChip(
                          label: Text(p.name),
                          selected: entered,
                          selectedColor: Color(p.colorValue),
                          labelStyle: TextStyle(
                            color: entered ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                          onSelected: (v) {
                            setState(() {
                              if (v) {
                                _selectedPlayerIds.add(p.id);
                              } else {
                                _selectedPlayerIds.remove(p.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isCreating ? null : _createComp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isCreating
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.black,
                                ),
                              )
                            : const Text(
                                'Launch Competition',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
