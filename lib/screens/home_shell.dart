import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/orders_refresh.dart';
import '../core/orders_store.dart';
import '../core/theme/abg_palette.dart';
import '../widgets/brand.dart';
import '../widgets/icon_badge.dart';
import '../widgets/soft_icon_button.dart';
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

  /// Tabs are built only after they are opened the first time, so hidden tabs
  /// do not fetch data at sign-in.
  final Set<int> _visitedTabs = {_dashboardTab};

  /// Shared between the dashboard, the pending list and the released list so
  /// all three read the same cached data instead of fetching duplicates.
  late final OrdersStore _store;

  /// Signals that an order was approved or rejected; the store then reloads
  /// the pending data and marks the released list as stale.
  final OrdersRefresh _ordersRefresh = OrdersRefresh();

  String get _title => switch (_index) {
    _dashboardTab => 'Dashboard',
    _ordersTab => 'Pending Orders',
    _ => 'Released Orders',
  };

  @override
  void initState() {
    super.initState();
    _store = OrdersStore(widget.auth);
    _ordersRefresh.addListener(_onOrdersChanged);
    _store.loadPendingOrders();
    _store.loadReleasedCount();
  }

  @override
  void dispose() {
    _ordersRefresh.removeListener(_onOrdersChanged);
    _ordersRefresh.dispose();
    _store.dispose();
    super.dispose();
  }

  void _onOrdersChanged() {
    if (!mounted) return;
    _store.loadPendingOrders(force: true);
    _store.loadReleasedCount(force: true);
    _store.markReleasedStale();
  }

  void _select(int index) {
    if (_index != index) {
      setState(() {
        _index = index;
        _visitedTabs.add(index);
      });
    }
    if (index == _ordersTab) {
      _store.loadPendingOrders();
    } else if (index == _releasedTab) {
      _store.loadReleasedOrders();
    }
  }

  Future<void> _signOut() => widget.auth.signOut();

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final mobile = KiteBreak.isMobile(context);
    final user = widget.auth.user;
    if (user == null) return const SizedBox.shrink();

    final content = IndexedStack(
      index: _index,
      children: [
        if (_visitedTabs.contains(_dashboardTab))
          DashboardScreen(
            auth: widget.auth,
            store: _store,
            refresh: _ordersRefresh,
            onOpenPendingOrders: () => _select(_ordersTab),
            onOpenReleasedOrders: () => _select(_releasedTab),
          )
        else
          const SizedBox.shrink(),
        if (_visitedTabs.contains(_ordersTab))
          OrdersScreen(
            auth: widget.auth,
            store: _store,
            refresh: _ordersRefresh,
          )
        else
          const SizedBox.shrink(),
        if (_visitedTabs.contains(_releasedTab))
          ReleasedOrdersScreen(auth: widget.auth, store: _store)
        else
          const SizedBox.shrink(),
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
      height: 64,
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
            const AbgLogo(size: 32),
            const SizedBox(width: KiteSpace.sm),
            Text(
              'ABIG',
              style: text.h4.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: KiteSpace.md),
          ],
          Expanded(
            child: Text(
              title,
              style: text.large.copyWith(fontWeight: FontWeight.w600),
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
          SoftIconButton(
            icon: brightness == Brightness.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            tooltip: brightness == Brightness.dark
                ? 'Light theme'
                : 'Dark theme',
            onPressed: () => onToggleTheme(brightness),
          ),
          if (!mobile) ...[
            const SizedBox(width: KiteSpace.md),
            KiteAvatar(name: user.displayName, size: 32),
            const SizedBox(width: KiteSpace.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Text(
                user.displayName,
                style: text.small.copyWith(fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(width: KiteSpace.sm),
          SoftIconButton(
            icon: Icons.logout_rounded,
            tooltip: 'Sign out',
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
                const AbgLogo(size: 38),
                const SizedBox(width: KiteSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ABIG',
                        style: text.h4.copyWith(fontWeight: FontWeight.w700),
                      ),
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
                SoftIconButton(
                  icon: Icons.logout_rounded,
                  tooltip: 'Sign out',
                  onPressed: onSignOut,
                  size: 36,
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
    final radius = BorderRadius.circular(12);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: active ? colors.infoSoft : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: KiteSpace.md,
              vertical: 11,
            ),
            child: Row(
              children: [
                Icon(
                  active ? activeIcon : icon,
                  size: 19,
                  color: active ? colors.primary : colors.mutedForeground,
                ),
                const SizedBox(width: KiteSpace.md),
                Expanded(
                  child: Text(
                    label,
                    style: text.small.copyWith(
                      color: active ? colors.primary : colors.mutedForeground,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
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
    final text = KiteText.of(context);
    final labelStyle = text.small.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w600,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        border: BorderDirectional(top: BorderSide(color: colors.border)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow,
            blurRadius: 20,
            offset: const Offset(0, -6),
            spreadRadius: -10,
          ),
        ],
      ),
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          indicatorColor: Colors.transparent,
          height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => labelStyle.copyWith(
              color: states.contains(WidgetState.selected)
                  ? colors.primary
                  : colors.mutedForeground,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              size: 21,
              color: states.contains(WidgetState.selected)
                  ? colors.primary
                  : colors.mutedForeground,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onSelect,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: _NavBadge(icon: Icons.dashboard_rounded),
              selectedIcon: _NavBadge(
                icon: Icons.dashboard_rounded,
                selected: true,
              ),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: _NavBadge(icon: Icons.receipt_long_rounded),
              selectedIcon: _NavBadge(
                icon: Icons.receipt_long_rounded,
                selected: true,
              ),
              label: 'Orders',
            ),
            NavigationDestination(
              icon: _NavBadge(icon: Icons.verified_rounded),
              selectedIcon: _NavBadge(
                icon: Icons.verified_rounded,
                selected: true,
              ),
              label: 'Released',
            ),
          ],
        ),
      ),
    );
  }
}

/// An image-like badge used for the bottom navigation destinations. The
/// selected tab gets the bright teal gradient tile with a white icon and a
/// soft glow; unselected tabs get a softer tinted tile with a teal icon.
class _NavBadge extends StatelessWidget {
  const _NavBadge({required this.icon, this.selected = false});

  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    if (selected) {
      return IconBadge(icon: icon, size: 30, radius: 10, iconSize: 17);
    }
    final palette = AbgColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconBadge(
      icon: icon,
      size: 30,
      radius: 10,
      iconSize: 16,
      colors: [palette.tealSoft, palette.tealSoft],
      iconColor: dark ? palette.tealBright : palette.tealDeep,
      borderColor: palette.teal.withValues(alpha: 0.20),
      glowOpacity: 0,
      highlightOpacity: 0.35,
    );
  }
}
