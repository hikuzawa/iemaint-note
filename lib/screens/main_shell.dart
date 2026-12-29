import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../services/ad_service.dart';
import '../theme/app_theme.dart';
import 'add_item_sheet.dart';
import 'cost_calendar_screen.dart';
import 'home_screen.dart';
import 'rooms_screen.dart';
import 'settings_screen.dart';

/// Root 4-tab shell matching approved Nordic Home Care Stitch screens:
/// Home / Rooms / Costs / Settings + calm pill FAB on tabs 0 & 1.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.enableAds = true});

  final bool enableAds;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _openAddSheet({bool openCustomTab = false}) {
    AddItemSheet.show(context, initialCustomTab: openCustomTab);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final pages = [
      HomeScreen(
        onOpenRoomsTab: () => setState(() => _index = 1),
        onOpenCostTab: () => setState(() => _index = 2),
        onOpenSettingsTab: () => setState(() => _index = 3),
        onOpenAddPresets: () => _openAddSheet(openCustomTab: false),
      ),
      RoomsScreen(
        onOpenAddSheet: () => _openAddSheet(openCustomTab: false),
      ),
      const CostCalendarScreen(),
      SettingsScreen(
        onOpenPresets: () => _openAddSheet(openCustomTab: false),
      ),
    ];

    final showFab = _index == 0 || _index == 1;

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: showFab
          ? FloatingActionButton.extended(
              heroTag: 'add_maintenance_fab',
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 2,
              shape: const StadiumBorder(),
              onPressed: () => _openAddSheet(),
              icon: const Icon(Icons.add_rounded, size: 22),
              label: Text(
                l10n.fabAdd,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BottomAdBanner(enabled: widget.enableAds),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    _NavTabItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: l10n.navHome,
                      active: _index == 0,
                      onTap: () => setState(() => _index = 0),
                    ),
                    _NavTabItem(
                      icon: Icons.place_outlined,
                      activeIcon: Icons.place_rounded,
                      label: l10n.navRooms,
                      active: _index == 1,
                      onTap: () => setState(() => _index = 1),
                    ),
                    _NavTabItem(
                      icon: Icons.payments_outlined,
                      activeIcon: Icons.payments_rounded,
                      label: l10n.navCosts,
                      active: _index == 2,
                      onTap: () => setState(() => _index = 2),
                    ),
                    _NavTabItem(
                      icon: Icons.settings_outlined,
                      activeIcon: Icons.settings_rounded,
                      label: l10n.navSettings,
                      active: _index == 3,
                      onTap: () => setState(() => _index = 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = active ? AppColors.primary : AppColors.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: active ? AppColors.navActivePill : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(active ? activeIcon : icon, size: 22, color: fg),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
