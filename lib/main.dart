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
