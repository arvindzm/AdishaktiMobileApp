import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class AssociateBottomNavBar extends StatelessWidget {
  const AssociateBottomNavBar({
    super.key,
    this.currentIndex,
  });

  final int? currentIndex;

  int _getSelectedIndex(BuildContext context) {
    if (currentIndex != null) return currentIndex!;
    try {
      final String location = GoRouterState.of(context).uri.toString();
      if (location.contains('Plot%20Availability') ||
          location.contains('Plot Availability') ||
          location.contains('/properties')) {
        return 1;
      }
      if (location.contains('Booking%20List') ||
          location.contains('Booking List') ||
          location.contains('/bookings')) {
        return 2;
      }
      if (location.contains('Direct%20List') ||
          location.contains('Direct List') ||
          location.contains('/clients')) {
        return 3;
      }
      if (location == '/associate' || location == '/associate/') {
        return 0;
      }
    } catch (_) {}
    return 0;
  }

  void _onTabTapped(BuildContext context, int index, int selectedIndex) {
    if (index == selectedIndex) return;
    _PremiumBottomNavBar.slideFrom = selectedIndex;

    switch (index) {
      case 0:
        context.go('/associate');
        break;
      case 1:
        context.go('/associate/properties');
        break;
      case 2:
        context.go('/associate/bookings');
        break;
      case 3:
        context.go('/associate/clients');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _getSelectedIndex(context);
    return _PremiumBottomNavBar(
      currentIndex: selectedIndex,
      items: [
        _NavItemData(Icons.dashboard_outlined, Icons.dashboard_rounded, 'Dashboard',
            () => _onTabTapped(context, 0, selectedIndex)),
        _NavItemData(Icons.home_work_outlined, Icons.home_work_rounded, 'Properties',
            () => _onTabTapped(context, 1, selectedIndex)),
        _NavItemData(Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Bookings',
            () => _onTabTapped(context, 2, selectedIndex)),
        _NavItemData(Icons.people_outline_rounded, Icons.people_rounded, 'Clients',
            () => _onTabTapped(context, 3, selectedIndex)),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM BOTTOM NAV BAR (sliding gold indicator)
// ════════════════════════════════════════════════════════════════════

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final VoidCallback onTap;
  const _NavItemData(this.icon, this.activeIcon, this.label, this.onTap);
}

class _PremiumBottomNavBar extends StatelessWidget {
  const _PremiumBottomNavBar({required this.currentIndex, required this.items});

  final int currentIndex;
  final List<_NavItemData> items;

  static int? slideFrom;

  static const _deepMaroon = Color(0xFF3A0A10);
  static const _maroon = Color(0xFF6B0F1A);
  static const _gold = Color(0xFFC9A24A);
  static const _goldLight = Color(0xFFF3E3B5);

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final from = (slideFrom ?? currentIndex).clamp(0, items.length - 1).toDouble();
    slideFrom = null;

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.only(bottom: bottomPadding > 0 ? bottomPadding * 0.4 : 6),
      child: Container(
        height: 70,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            colors: [Color(0xFF4A0E14), _deepMaroon, Color(0xFF2A060A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: _gold.withValues(alpha: 0.28), width: 1),
          boxShadow: [
            BoxShadow(color: _deepMaroon.withValues(alpha: 0.45), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth / items.length;
            final sel = currentIndex.clamp(0, items.length - 1);
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 1.2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        _gold.withValues(alpha: 0),
                        _gold.withValues(alpha: 0.7),
                        _gold.withValues(alpha: 0),
                      ]),
                    ),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: from, end: sel.toDouble()),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  builder: (context, v, _) => Stack(children: [
                    Positioned(
                      left: w * v + 6,
                      top: 7,
                      bottom: 7,
                      width: w - 12,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF8B1A24), _maroon],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          border: Border.all(color: _gold.withValues(alpha: 0.45)),
                          boxShadow: [
                            BoxShadow(color: _maroon.withValues(alpha: 0.6), blurRadius: 12, offset: const Offset(0, 3)),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: w * v + w / 2 - 9,
                      top: 3,
                      child: Container(
                        width: 18,
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_gold, _goldLight]),
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.8), blurRadius: 6)],
                        ),
                      ),
                    ),
                  ]),
                ),
                Row(
                  children: List.generate(items.length, (i) {
                    final it = items[i];
                    final active = i == sel;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        splashColor: _gold.withValues(alpha: 0.15),
                        highlightColor: Colors.transparent,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          it.onTap();
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: active ? 1.12 : 1,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutBack,
                              child: active
                                  ? ShaderMask(
                                      shaderCallback: (r) => const LinearGradient(
                                        colors: [_goldLight, _gold],
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                      ).createShader(r),
                                      child: Icon(it.activeIcon, color: Colors.white, size: 23),
                                    )
                                  : Icon(it.icon, color: Colors.white.withValues(alpha: 0.6), size: 22),
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                it.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                  color: active ? _goldLight : Colors.white.withValues(alpha: 0.6),
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
