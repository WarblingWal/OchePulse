import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/player_avatar.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';
import 'live_match_screen.dart';

class MatchSetupScreen extends StatefulWidget {
  final String competitionId;
  final String competitionName;
  final PlayerModel? preselectedPlayer1;
  final PlayerModel? preselectedPlayer2;

  const MatchSetupScreen({
    super.key,
    this.competitionId = '',
    this.competitionName = 'Friendly Match',
    this.preselectedPlayer1,
    this.preselectedPlayer2,
  });

  @override
  State<MatchSetupScreen> createState() => _MatchSetupScreenState();
}

class _MatchSetupScreenState extends State<MatchSetupScreen> {
  final _firebaseService = FirebaseService();

  PlayerModel? _player1;
  PlayerModel? _player2;
  bool _player1ThrowsFirst = true;

  // Floating Top Rules Menu State
  bool _rulesExpanded = false;
  String _gameMode = '501'; // '501', '301', '101'
  bool _doubleIn = false;
  bool _doubleOut = true;
  bool _useSets = false;
  int _setsToWin = 2;
  int _legsPerSet = 2;
  int _legsToWin = 1;

  @override
  void initState() {
    super.initState();
    _player1 = widget.preselectedPlayer1;
    _player2 = widget.preselectedPlayer2;
  }

  void _togglePlayerSelection(PlayerModel player) {
    setState(() {
      if (_player1?.id == player.id) {
        _player1 = _player2;
        _player2 = null;
        _player1ThrowsFirst = true;
      } else if (_player2?.id == player.id) {
        _player2 = null;
      } else if (_player1 == null) {
        _player1 = player;
      } else if (_player2 == null) {
        _player2 = player;
      } else {
        _player2 = player;
      }
    });
  }

  void _startMatch() {
    if (_player1 == null || _player2 == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select 2 players first!')));
      return;
    }

    final firstThrower = _player1ThrowsFirst ? _player1! : _player2!;
    final secondThrower = _player1ThrowsFirst ? _player2! : _player1!;
    final effectiveSetsToWin = _useSets ? _setsToWin : 1;
    final effectiveLegsPerSet = _useSets ? _legsPerSet : _legsToWin;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LiveMatchScreen(
          player1: firstThrower,
          player2: secondThrower,
          gameMode: _gameMode,
          doubleIn: _doubleIn,
          doubleOut: _doubleOut,
          setsToWin: effectiveSetsToWin,
          legsPerSet: effectiveLegsPerSet,
          legsToWin: effectiveLegsPerSet,
          competitionId: widget.competitionId,
          competitionName: widget.competitionName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final readyToStart = _player1 != null && _player2 != null;

    return Scaffold(
      body: GlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top Floating Rules Pill with Green Tick
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.neonGreen.withValues(alpha: 0.4),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.of(context).pop(),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.close_rounded, size: 22),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(
                                    () => _rulesExpanded = !_rulesExpanded,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _useSets
                                              ? '$_gameMode • ${_doubleIn ? 'DI/' : ''}${_doubleOut ? 'DO' : 'SO'} • First to $_setsToWin Sets ($_legsPerSet Legs)'
                                              : '$_gameMode • ${_doubleIn ? 'DI/' : ''}${_doubleOut ? 'DO' : 'SO'} • First to $_legsToWin ${_legsToWin == 1 ? 'Leg' : 'Legs'}',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        _rulesExpanded
                                            ? Icons.keyboard_arrow_up_rounded
                                            : Icons.keyboard_arrow_down_rounded,
                                        color: AppColors.neonGreen,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Green Tick Launch Button
                              GestureDetector(
                                onTap: readyToStart ? _startMatch : null,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: readyToStart
                                        ? AppColors.neonGreen
                                        : Colors.white.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.check_rounded,
                                    size: 20,
                                    color: readyToStart
                                        ? Colors.black
                                        : Colors.white38,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_rulesExpanded) ...[
                            const Divider(height: 20, color: Colors.white12),
                            // Starting Score Mode Chips
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: ['501', '301', '101'].map((mode) {
                                final selected = _gameMode == mode;
                                return ChoiceChip(
                                  label: Text(mode),
                                  selected: selected,
                                  selectedColor: AppColors.neonGreen,
                                  labelStyle: TextStyle(
                                    color: selected
                                        ? Colors.black
                                        : Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _gameMode = mode),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),
                            // Double In / Double Out
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                FilterChip(
                                  label: const Text('Double In'),
                                  selected: _doubleIn,
                                  selectedColor: AppColors.cyan,
                                  labelStyle: TextStyle(
                                    color: _doubleIn
                                        ? Colors.black
                                        : Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  onSelected: (v) =>
                                      setState(() => _doubleIn = v),
                                ),
                                FilterChip(
                                  label: const Text('Double Out'),
                                  selected: _doubleOut,
                                  selectedColor: AppColors.neonGreen,
                                  labelStyle: TextStyle(
                                    color: _doubleOut
                                        ? Colors.black
                                        : Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  onSelected: (v) =>
                                      setState(() => _doubleOut = v),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Legs Only vs Sets & Legs Selector
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ChoiceChip(
                                  label: const Text('Legs Only'),
                                  selected: !_useSets,
                                  selectedColor: AppColors.cyan,
                                  labelStyle: TextStyle(
                                    color: !_useSets
                                        ? Colors.black
                                        : Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _useSets = false),
                                ),
                                const SizedBox(width: 10),
                                ChoiceChip(
                                  label: const Text('Sets & Legs'),
                                  selected: _useSets,
                                  selectedColor: AppColors.gold,
                                  labelStyle: TextStyle(
                                    color: _useSets
                                        ? Colors.black
                                        : Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _useSets = true),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (!_useSets)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Match Length:',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  DropdownButton<int>(
                                    value: _legsToWin,
                                    dropdownColor: AppColors.bgMid,
                                    underline: const SizedBox(),
                                    items: [1, 2, 3, 4, 5].map((legs) {
                                      return DropdownMenuItem(
                                        value: legs,
                                        child: Text(
                                          'First to $legs ${legs == 1 ? 'Leg' : 'Legs'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: AppColors.neonGreen,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _legsToWin = v);
                                      }
                                    },
                                  ),
                                ],
                              )
                            else
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  DropdownButton<int>(
                                    value: _setsToWin,
                                    dropdownColor: AppColors.bgMid,
                                    underline: const SizedBox(),
                                    items: [1, 2, 3, 4, 5].map((sets) {
                                      return DropdownMenuItem(
                                        value: sets,
                                        child: Text(
                                          'First to $sets ${sets == 1 ? 'Set' : 'Sets'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: AppColors.gold,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _setsToWin = v);
                                      }
                                    },
                                  ),
                                  DropdownButton<int>(
                                    value: _legsPerSet,
                                    dropdownColor: AppColors.bgMid,
                                    underline: const SizedBox(),
                                    items: [1, 2, 3, 4, 5].map((legs) {
                                      return DropdownMenuItem(
                                        value: legs,
                                        child: Text(
                                          'First to $legs ${legs == 1 ? 'Leg' : 'Legs'}/Set',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: AppColors.neonGreen,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _legsPerSet = v);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.neonGreen.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.neonGreen.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              child: Text(
                                _useSets
                                    ? 'Start on $_gameMode. Win $_legsPerSet ${_legsPerSet == 1 ? 'leg' : 'legs'} to win a set, and $_setsToWin ${_setsToWin == 1 ? 'set' : 'sets'} to win the match. '
                                          '${_doubleIn ? 'Double In required. ' : 'Straight In. '}'
                                          '${_doubleOut ? 'Double Out required.' : 'Straight Out.'}'
                                    : 'Start on $_gameMode and race to $_legsToWin ${_legsToWin == 1 ? 'leg' : 'legs'}. '
                                          '${_doubleIn ? 'Must hit a Double or Bullseye before scoring begins. ' : 'Straight In (any segment scores immediately). '}'
                                          '${_doubleOut ? 'Must reach exact 0 on a Double or Bullseye.' : 'Straight Out (any segment reaching 0 wins).'}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              Expanded(
                child: StreamBuilder<List<PlayerModel>>(
                  stream: _firebaseService.watchPlayers(),
                  builder: (context, snapshot) {
                    final players = snapshot.data ?? [];

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        // Closest to the Bull Throw Order Selector
                        if (readyToStart) ...[
                          GlassCard(
                            borderColor: AppColors.gold.withValues(alpha: 0.45),
                            child: Column(
                              children: [
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.gps_fixed_rounded,
                                      color: AppColors.gold,
                                      size: 18,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'CLOSEST TO THE BULL (1 DART)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        letterSpacing: 1.4,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.gold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Tap who throws first, then press the green tick above!',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.7),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _BullChoiceTile(
                                        player: _player1!,
                                        throwsFirst: _player1ThrowsFirst,
                                        onTap: () => setState(
                                          () => _player1ThrowsFirst = true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _BullChoiceTile(
                                        player: _player2!,
                                        throwsFirst: !_player1ThrowsFirst,
                                        onTap: () => setState(
                                          () => _player1ThrowsFirst = false,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        Text(
                          'SELECT 2 PLAYERS',
                          style: TextStyle(
                            fontSize: 12,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w800,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 10),

                        if (players.isEmpty)
                          GlassCard(
                            child: Text(
                              'No players found yet — go to the Players tab first to add your family profiles!',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          )
                        else
                          ...players.map((p) {
                            final isP1 = _player1?.id == p.id;
                            final isP2 = _player2?.id == p.id;
                            final selected = isP1 || isP2;
                            final accent = Color(p.colorValue);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: GlassCard(
                                borderColor: selected
                                    ? accent
                                    : Colors.white.withValues(alpha: 0.12),
                                onTap: () => _togglePlayerSelection(p),
                                child: Row(
                                  children: [
                                    PlayerAvatar(
                                      name: p.name,
                                      photoUrl: p.photoUrl,
                                      accentColor: accent,
                                      radius: 22,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.name,
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            p.tagline,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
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
                                    if (selected)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accent,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          isP1 ? 'P1' : 'P2',
                                          style: const TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BullChoiceTile extends StatelessWidget {
  final PlayerModel player;
  final bool throwsFirst;
  final VoidCallback onTap;

  const _BullChoiceTile({
    required this.player,
    required this.throwsFirst,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Color(player.colorValue);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: throwsFirst
              ? accent.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: throwsFirst ? accent : Colors.white12,
            width: throwsFirst ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            PlayerAvatar(
              name: player.name,
              photoUrl: player.photoUrl,
              accentColor: accent,
              radius: 20,
            ),
            const SizedBox(height: 8),
            Text(
              player.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              throwsFirst ? 'THROWS 1ST' : '2nd',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: throwsFirst ? accent : Colors.white54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
