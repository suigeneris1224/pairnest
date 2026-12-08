import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/motion/motion.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/palettes.dart';
import '../../core/theme/tokens.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  // (outlined, filled, label) — outlined when idle, filled when active.
  static const _items = [
    (AppIcons.home, AppIcons.homeFill, 'Home'),
    (AppIcons.activity, AppIcons.activityFill, 'Activity'),
    (AppIcons.goals, AppIcons.goalsFill, 'Goals'),
    (AppIcons.heart, AppIcons.heartFill, 'Feelings'),
    (AppIcons.people, AppIcons.peopleFill, 'Us'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return Scaffold(
      extendBody: true,
      body: shell,
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          height: 66,
          decoration: BoxDecoration(
            // Frosted, but opaque enough that labels read over any content.
            color: p.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: p.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          // Frosted: the tab bar floats over the page, so content blurs
          // through it as it scrolls past.
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: _NavItem(
                        icon: _items[i].$1,
                        activeIcon: _items[i].$2,
                        label: _items[i].$3,
                        selected: shell.currentIndex == i,
                        onTap: () {
                          if (i != shell.currentIndex) Haptics.selection();
                          shell.goBranch(i, initialLocation: i == shell.currentIndex);
                        },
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

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.activeIcon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    // Unselected tabs sit on a frosted bar that content scrolls under, so
    // they're darker than ordinary muted text to stay readable over it.
    final color = selected ? p.primaryDeep : Color.lerp(p.muted, p.text, 0.5)!;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // A soft pill grows behind the active icon.
            AnimatedContainer(
              duration: Motion.durationOf(context, Motion.medium),
              curve: Motion.spring,
              width: selected ? 56 : 32,
              height: 32,
              decoration: BoxDecoration(
                color: selected ? p.soft.withValues(alpha: p.isDark ? 1 : 0.9) : p.soft.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              child: AnimatedScale(
                scale: selected && !Motion.reduced(context) ? 1.06 : 1,
                duration: Motion.medium,
                curve: Motion.spring,
                child: AnimatedSwitcher(
                  duration: Motion.fast,
                  child: Icon(selected ? activeIcon : icon, key: ValueKey(selected), color: color, size: 22),
                ),
              ),
            ),
            const SizedBox(height: 4),
            ExcludeSemantics(
              child: AnimatedDefaultTextStyle(
                duration: Motion.durationOf(context, Motion.fast),
                style: TextStyle(fontSize: TextSize.caption, color: color, fontWeight: selected ? FontWeight.w800 : FontWeight.w600),
                child: Text(label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
