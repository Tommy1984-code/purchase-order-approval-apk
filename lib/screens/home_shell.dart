import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/orders_refresh.dart';
import 'dashboard_screen.dart';
import 'orders_screen.dart';
import 'released_orders_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.auth,
    required this.onToggleTheme,
  });

  final AuthController auth;
  final void Function(Brightness brightness) onToggleTheme;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const int _dashboardTab = 0;
  static const int _ordersTab = 1;
  static const int _releasedTab = 2;

  int _index = _dashboardTab;

  /// Shared between the dashboard, the pending list and the released list so
  /// all three reload together after an order is approved or rejected or when
  /// any of them is refreshed.
  final OrdersRefresh _ordersRefresh = OrdersRefresh();

  String get _title => switch (_index) {
    _dashboardTab => 'Dashboard',
    _ordersTab => 'Pending Orders',
    _ => 'Released Orders',
  };

  void _select(int index) => setState(() => _index = index);

  Future<void> _signOut() => widget.auth.signOut();

  @override
  void dispose() {
    _ordersRefresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final mobile = KiteBreak.isMobile(context);
    final user = widget.auth.user;
    if (user == null) return const SizedBox.shrink();

    final content = IndexedStack(
      index: _index,
      children: [
        DashboardScreen(
          auth: widget.auth,
          refresh: _ordersRefresh,
          onOpenPendingOrders: () => _select(_ordersTab),
          onOpenReleasedOrders: () => _select(_releasedTab),
        ),
        OrdersScreen(auth: widget.auth, refresh: _ordersRefresh),
        ReleasedOrdersScreen(auth: widget.auth, refresh: _ordersRefresh),
      ],
    );

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: mobile
            ? Column(
                children: [
                  _TopBar(
                    title: _title,
                    user: user,
                    mobile: true,
                    onToggleTheme: widget.onToggleTheme,
                    onSignOut: _signOut,
                  ),
                  Expanded(child: content),
                  _BottomBar(index: _index, onSelect: _select),
                ],
              )
            : Row(
                children: [
                  SizedBox(
                    width: 248,
                    child: _Sidebar(
                      index: _index,
                      user: user,
                      onSelect: _select,
                      onSignOut: _signOut,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _TopBar(
                          title: _title,
                          user: user,
                          mobile: false,
                          onToggleTheme: widget.onToggleTheme,
                          onSignOut: _signOut,
                        ),
                        Expanded(child: content),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.user,
    required this.mobile,
    required this.onToggleTheme,
    required this.onSignOut,
  });

  final String title;
  final SessionUser user;
  final bool mobile;
  final void Function(Brightness brightness) onToggleTheme;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    final brightness = Theme.of(context).brightness;

    return Container(
      height: 60,
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? KiteSpace.lg : KiteSpace.xl,
      ),
      decoration: BoxDecoration(
        color: colors.card,
        border: BorderDirectional(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          if (mobile) ...[
            Icon(Icons.change_history, size: 20, color: colors.primary),
            const SizedBox(width: KiteSpace.sm),
            Text('ABIG', style: text.h4),
            const SizedBox(width: KiteSpace.md),
          ],
          Expanded(
            child: Text(
              title,
              style: text.large,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (mobile && user.company.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: KiteSpace.xs),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: Text(
                  user.company,
                  style: text.muted.copyWith(fontSize: 11),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          IconButton(
            tooltip: brightness == Brightness.dark ? 'Light theme' : 'Dark theme',
            iconSize: 18,
            color: colors.mutedForeground,
            icon: Icon(
              brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => onToggleTheme(brightness),
          ),
          if (!mobile) ...[
            const SizedBox(width: KiteSpace.sm),
            KiteAvatar(name: user.displayName, size: 28),
            const SizedBox(width: KiteSpace.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Text(
                user.displayName,
                style: text.small,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(width: KiteSpace.xs),
          IconButton(
            tooltip: 'Sign out',
            iconSize: 18,
            color: colors.mutedForeground,
            icon: const Icon(Icons.logout),
            onPressed: onSignOut,
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.index,
    required this.user,
    required this.onSelect,
    required this.onSignOut,
  });

  final int index;
  final SessionUser user;
  final ValueChanged<int> onSelect;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        border: BorderDirectional(end: BorderSide(color: colors.border)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              KiteSpace.xl,
              KiteSpace.xl,
              KiteSpace.xl,
              KiteSpace.lg,
            ),
            child: Row(
              children: [
                Icon(Icons.change_history, size: 20, color: colors.primary),
                const SizedBox(width: KiteSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ABIG', style: text.h4),
                      Text(
                        'Purchase Approval',
                        style: text.muted.copyWith(fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: KiteSpace.md),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    KiteSpace.md,
                    KiteSpace.sm,
                    KiteSpace.md,
                    KiteSpace.xs,
                  ),
                  child: Text(
                    'MENU',
                    style: text.muted.copyWith(
                      fontSize: 10,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _NavTile(
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard,
                  label: 'Dashboard',
                  active: index == 0,
                  onTap: () => onSelect(0),
                ),
                _NavTile(
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long,
                  label: 'Pending Orders',
                  active: index == 1,
                  onTap: () => onSelect(1),
                ),
                _NavTile(
                  icon: Icons.verified_outlined,
                  activeIcon: Icons.verified,
                  label: 'Released Orders',
                  active: index == 2,
                  onTap: () => onSelect(2),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(KiteSpace.md),
            child: Row(
              children: [
                KiteAvatar(name: user.displayName, size: 32),
                const SizedBox(width: KiteSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        style: text.small,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        user.identity,
                        style: text.muted.copyWith(fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        user.company,
                        style: text.muted.copyWith(fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sign out',
                  iconSize: 18,
                  color: colors.mutedForeground,
                  icon: const Icon(Icons.logout),
                  onPressed: onSignOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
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
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: active ? colors.accent : Colors.transparent,
        borderRadius: KiteRadius.allSm,
        child: InkWell(
          borderRadius: KiteRadius.allSm,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: KiteSpace.md,
              vertical: 10,
            ),
            child: Row(
              children: [
                Icon(
                  active ? activeIcon : icon,
                  size: 18,
                  color: active ? colors.foreground : colors.mutedForeground,
                ),
                const SizedBox(width: KiteSpace.md),
                Expanded(
                  child: Text(
                    label,
                    style: text.small.copyWith(
                      color: active
                          ? colors.foreground
                          : colors.mutedForeground,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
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

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    return NavigationBar(
      backgroundColor: colors.card,
      indicatorColor: colors.accent,
      selectedIndex: index,
      onDestinationSelected: onSelect,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined, size: 20),
          selectedIcon: Icon(Icons.dashboard, size: 20),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined, size: 20),
          selectedIcon: Icon(Icons.receipt_long, size: 20),
          label: 'Orders',
        ),
        NavigationDestination(
          icon: Icon(Icons.verified_outlined, size: 20),
          selectedIcon: Icon(Icons.verified, size: 20),
          label: 'Released',
        ),
      ],
    );
  }
}
