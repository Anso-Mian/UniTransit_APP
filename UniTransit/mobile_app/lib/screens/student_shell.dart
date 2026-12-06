import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/top_bar.dart';
import 'find_route_screen.dart';
import 'home_screen.dart';
import 'my_account_screen.dart';
import 'my_uni_bus_screen.dart';
import 'travel_alerts_screen.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  // -1 = Home (via top Home pill), 0..3 = 4 bottom nav tabs
  int _selectedIndex = -1;
  String _initialRouteQuery = '';
  bool _openLiveBus = false;

  void _openTab(int index, {String query = '', bool live = false}) {
    setState(() {
      _selectedIndex = index;
      _openLiveBus = live;
      if (query.isNotEmpty) {
        _initialRouteQuery = query;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    Widget body;
    if (_selectedIndex == -1) {
      body = HomeScreen(
        onSearchRoute: (q) => _openTab(0, query: q),
        onOpenSchedule: () => _openTab(1, live: false),
        onOpenLiveTracking: () => _openTab(1, live: true),
        onOpenAlerts: () => _openTab(2),
      );
    } else if (_selectedIndex == 0) {
      body = FindRouteScreen(initialQuery: _initialRouteQuery);
    } else if (_selectedIndex == 1) {
      body = MyUniBusScreen(openLiveImmediately: _openLiveBus);
    } else if (_selectedIndex == 2) {
      body = const TravelAlertsScreen();
    } else {
      body = const MyAccountScreen();
    }

    return Directionality(
      textDirection: state.textDirection,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              UniTransitTopBar(
                showHomePill: true,
                isHomeActive: _selectedIndex == -1,
                onHomeTap: () => setState(() => _selectedIndex = -1),
              ),
              Expanded(child: body),
            ],
          ),
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.alt_route_rounded,
                  label: state.tr('findRoute'),
                  selected: _selectedIndex == 0,
                  onTap: () => _openTab(0),
                ),
                _NavItem(
                  icon: Icons.directions_bus_outlined,
                  label: state.tr('myUniBus'),
                  selected: _selectedIndex == 1,
                  onTap: () => _openTab(1),
                ),
                _NavItem(
                  icon: Icons.notifications_none_rounded,
                  label: state.tr('travelAlerts'),
                  selected: _selectedIndex == 2,
                  badgeCount: state.alerts.length,
                  onTap: () => _openTab(2),
                ),
                _NavItem(
                  icon: Icons.person_outline_rounded,
                  label: state.tr('myAccount'),
                  selected: _selectedIndex == 3,
                  onTap: () => _openTab(3),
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
  final IconData icon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          color: selected ? AppColors.activeTabFill : Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color:
                        selected ? AppColors.primaryGreen : AppColors.textMuted,
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: -6,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.accentGold,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color:
                      selected ? AppColors.primaryGreen : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
