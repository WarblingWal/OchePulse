import 'dart:ui';

import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'models/group_model.dart';
import 'screens/academy/academy_screen.dart';
import 'screens/compete/compete_screen.dart';
import 'screens/home/group_switcher_sheet.dart';
import 'screens/home/home_screen.dart';
import 'screens/home/rules_guide_screen.dart';
import 'screens/match/match_setup_screen.dart';
import 'screens/players/players_screen.dart';
import 'screens/records/records_screen.dart';
import 'services/firebase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 5));
  } catch (e) {
    debugPrint('Firebase init warning: $e');
  }
  await FirebaseService.initLocalSession();
  runApp(const OchePulseApp());
}

class OchePulseApp extends StatelessWidget {
  const OchePulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OchePulse',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkGlassTheme,
      home: const MainShellScreen(),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final _firebaseService = FirebaseService();
  int _selectedIndex = 0;

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.emoji_events_rounded, label: 'Compete'),
    _NavItem(icon: Icons.school_rounded, label: 'Academy'),
    _NavItem(icon: Icons.leaderboard_rounded, label: 'Records'),
    _NavItem(icon: Icons.people_alt_rounded, label: 'Players'),
  ];

  void _openGroupSwitcher() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const GroupSwitcherSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = _navItems[_selectedIndex];

    return ValueListenableBuilder<String>(
      valueListenable: FirebaseService.activeGroupIdNotifier,
      builder: (context, activeGroupId, _) {
        if (activeGroupId.isEmpty) {
          return const _WelcomeOnboardingScreen();
        }

        final screens = [
          HomeScreen(key: ValueKey('home_$activeGroupId')),
          CompeteScreen(key: ValueKey('compete_$activeGroupId')),
          AcademyScreen(key: ValueKey('academy_$activeGroupId')),
          RecordsScreen(key: ValueKey('records_$activeGroupId')),
          PlayersScreen(key: ValueKey('players_$activeGroupId')),
        ];

        return Scaffold(
          extendBody: true,
          body: GlassBackground(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RichText(
                                text: const TextSpan(
                                  style: TextStyle(
                                    fontSize: 13,
                                    letterSpacing: 2.2,
                                    fontWeight: FontWeight.w900,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'OCHE',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    TextSpan(
                                      text: 'PULSE',
                                      style: TextStyle(
                                        color: AppColors.neonGreen,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              // Interactive Group / Join Code Switcher Pill
                              StreamBuilder<GroupModel?>(
                                stream: _firebaseService.watchCurrentGroup(),
                                builder: (context, groupSnap) {
                                  final group = groupSnap.data;
                                  final groupName =
                                      group?.name ?? 'Family Darts';
                                  final joinCode = group?.joinCode ?? 'FAMILY';

                                  return GestureDetector(
                                    onTap: _openGroupSwitcher,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.neonGreen.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.neonGreen.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              '${groupName.toUpperCase()} • $joinCode',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                letterSpacing: 1.2,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.neonGreen,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(
                                            Icons.swap_horiz_rounded,
                                            size: 14,
                                            color: AppColors.neonGreen,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 6),
                              Text(
                                currentTab.label,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            GlassCard(
                              padding: const EdgeInsets.all(10),
                              borderRadius: 30,
                              borderColor: AppColors.cyan.withValues(
                                alpha: 0.45,
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const RulesGuideScreen(),
                                  ),
                                );
                              },
                              child: const Icon(
                                Icons.help_outline_rounded,
                                color: AppColors.cyan,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 8),
                            GlassCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              borderRadius: 30,
                              borderColor: AppColors.neonGreen.withValues(
                                alpha: 0.5,
                              ),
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
                                    Icons.play_arrow_rounded,
                                    color: AppColors.neonGreen,
                                    size: 20,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'PLAY',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                      color: AppColors.neonGreen,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(child: screens[_selectedIndex]),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(_navItems.length, (index) {
                        final item = _navItems[index];
                        final isSelected = index == _selectedIndex;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedIndex = index),
                          behavior: HitTestBehavior.opaque,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.neonGreen.withValues(alpha: 0.18)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  item.icon,
                                  color: isSelected
                                      ? AppColors.neonGreen
                                      : Colors.white.withValues(alpha: 0.6),
                                  size: 24,
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    item.label,
                                    style: const TextStyle(
                                      color: AppColors.neonGreen,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}

class _WelcomeOnboardingScreen extends StatefulWidget {
  const _WelcomeOnboardingScreen();

  @override
  State<_WelcomeOnboardingScreen> createState() =>
      _WelcomeOnboardingScreenState();
}

class _WelcomeOnboardingScreenState extends State<_WelcomeOnboardingScreen> {
  final _firebaseService = FirebaseService();
  final _createNameController = TextEditingController();
  final _joinCodeController = TextEditingController();
  final _restoreCodeController = TextEditingController();

  bool _isBusy = false;

  @override
  void dispose() {
    _createNameController.dispose();
    _joinCodeController.dispose();
    _restoreCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    final name = _createNameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a name for your darts group!')),
      );
      return;
    }
    setState(() => _isBusy = true);
    try {
      final created = await _firebaseService.createGroup(name);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Created "${created.name}"! Invite code: ${created.joinCode}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleJoin() async {
    final code = _joinCodeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      return;
    }
    setState(() => _isBusy = true);
    try {
      final joined = await _firebaseService.joinGroupByCode(code);
      if (!mounted) {
        return;
      }
      if (joined == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No group found with that code — check and retry!'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleRestore() async {
    final code = _restoreCodeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      return;
    }
    setState(() => _isBusy = true);
    try {
      final restored = await _firebaseService.restoreProfileByCode(code);
      if (!mounted) {
        return;
      }
      if (!restored) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No profile found for that recovery code — check and retry!',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile & groups restored!')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlassBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.gps_fixed_rounded,
                    size: 56,
                    color: AppColors.neonGreen,
                  ),
                  const SizedBox(height: 12),
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 30,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w900,
                      ),
                      children: [
                        TextSpan(
                          text: 'OCHE',
                          style: TextStyle(color: Colors.white),
                        ),
                        TextSpan(
                          text: 'PULSE',
                          style: TextStyle(color: AppColors.neonGreen),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Create your private darts group or join an existing one to step up to the oche.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 1. Create a New Group
                  GlassCard(
                    borderColor: AppColors.neonGreen.withValues(alpha: 0.45),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '1. CREATE A NEW GROUP',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.8,
                            fontWeight: FontWeight.w900,
                            color: AppColors.neonGreen,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _createNameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            hintText: 'e.g. Family Darts or Pub League',
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.06),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _isBusy ? null : _handleCreate,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.neonGreen,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Create Group',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Join with 6-Char Invite Code
                  GlassCard(
                    borderColor: AppColors.cyan.withValues(alpha: 0.4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '2. JOIN WITH GROUP CODE',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.8,
                            fontWeight: FontWeight.w900,
                            color: AppColors.cyan,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _joinCodeController,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: InputDecoration(
                                  hintText: 'e.g. BULL26',
                                  filled: true,
                                  fillColor: Colors.white.withValues(
                                    alpha: 0.06,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _isBusy ? null : _handleJoin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.cyan,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  'Join',
                                  style: TextStyle(fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Restore Profile on a New Phone
                  GlassCard(
                    borderColor: AppColors.gold.withValues(alpha: 0.35),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '3. NEW PHONE? RESTORE MY PROFILE',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w900,
                            color: AppColors.gold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _restoreCodeController,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: InputDecoration(
                                  hintText: 'e.g. OCH-94K2',
                                  filled: true,
                                  fillColor: Colors.white.withValues(
                                    alpha: 0.06,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _isBusy ? null : _handleRestore,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.gold,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  'Restore',
                                  style: TextStyle(fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
