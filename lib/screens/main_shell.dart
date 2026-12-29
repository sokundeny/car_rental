import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'chat_screens.dart';
import 'home_screen.dart';
import 'manage_screen.dart';
import 'profile_screen.dart';
import 'rents_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // Owners and admins get their tools in place of the Message tab.
    // They open their messages from the top of that screen.
    final items = [
      (Icons.home_rounded, 'Home'),
      if (state.admin)
        (Icons.admin_panel_settings, 'Admin')
      else if (state.isOwner)
        (Icons.garage, 'My Cars')
      else
        (Icons.forum_rounded, 'Message'),
      (Icons.car_rental, 'My Rents'),
      (Icons.person, 'Profile'),
    ];
    return Scaffold(
      // Content scrolls behind the bar, while messages appear above it.
      extendBody: true,
      body: IndexedStack(
        index: _tab,
        children: [
          const HomeScreen(),
          state.canManage ? const ManageScreen() : const _Messages(),
          RentsScreen(onBrowse: () => setState(() => _tab = 0)),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00FFFFFF), Color(0xE6FFFFFF)],
          ),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: const ShapeDecoration(
              color: AppColors.nav,
              shape: StadiumBorder(),
            ),
            child: Row(
              children: [
                for (final (i, (icon, label)) in items.indexed)
                  Expanded(
                    child: Semantics(
                      selected: i == _tab,
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _tab = i),
                        child: _NavItem(
                          icon,
                          label,
                          active: i == _tab,
                          // Messages are in, or opened from, the second tab.
                          badge: i == 1 ? state.unreadChats : 0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem(this.icon, this.label, {required this.active, this.badge = 0});

  final IconData icon;
  final String label;
  final bool active;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.yellow : AppColors.navIdle;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        UnreadBadge(badge, child: Icon(icon, color: color, size: 26)),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          style: text(14, color: color, family: 'Outfit'),
        ),
      ],
    );
  }
}

class _Messages extends StatelessWidget {
  const _Messages();

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text('Messages', style: text(22, weight: semibold)),
        ),
        // Leaves room for the navigation bar.
        const Expanded(child: ChatList(bottomPadding: 130)),
      ],
    ),
  );
}
