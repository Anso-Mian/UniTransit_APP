import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/route_model.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';

enum _BusSubView { overview, details, liveTracking }

class MyUniBusScreen extends StatefulWidget {
  final bool openLiveImmediately;

  const MyUniBusScreen({super.key, this.openLiveImmediately = false});

  @override
  State<MyUniBusScreen> createState() => _MyUniBusScreenState();
}

class _MyUniBusScreenState extends State<MyUniBusScreen> {
  String? _selectedRouteNumber;
  late _BusSubView _view;

  @override
  void initState() {
    super.initState();
    _view = widget.openLiveImmediately
        ? _BusSubView.liveTracking
        : _BusSubView.overview;
  }

  RouteModel? _resolveSelectedRoute(AppState state) {
    if (state.routes.isEmpty) return null;
    if (_selectedRouteNumber != null) {
      final found = state.routes
          .where((r) => r.routeNumber == _selectedRouteNumber)
          .toList();
      if (found.isNotEmpty) return found.first;
    }
    if (state.savedRoutes.isNotEmpty) {
      final savedMatch = state.routes
          .where((r) => r.routeNumber == state.savedRoutes.first)
          .toList();
      if (savedMatch.isNotEmpty) return savedMatch.first;
    }
    return state.routes.first;
  }

  void _pickBus(AppState state) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select your regular bus',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            ...state.routes.map(
              (r) => ListTile(
                leading: const Icon(Icons.directions_bus_outlined,
                    color: AppColors.primaryGreen),
                title: Text(r.routeNumber,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(r.name),
                trailing: state.liveBuses.containsKey(r.routeNumber)
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.activeTabFill,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Live',
                          style: TextStyle(
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      )
                    : null,
                onTap: () {
                  setState(() => _selectedRouteNumber = r.routeNumber);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final route = _resolveSelectedRoute(state);

    if (route == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.directions_bus_outlined,
                  size: 48, color: AppColors.primaryGreen),
              const SizedBox(height: 12),
              const Text(
                'No routes loaded yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: state.refreshData,
                child: Text(state.tr('retry')),
              ),
            ],
          ),
        ),
      );
    }

    switch (_view) {
      case _BusSubView.overview:
        return _buildOverview(state, route);
      case _BusSubView.details:
        return _buildRouteDetails(state, route);
      case _BusSubView.liveTracking:
        return _buildLiveTracking(state, route);
    }
  }

  // UB-01 My Uni Bus Overview
  Widget _buildOverview(AppState state, RouteModel route) {
    final isLive = state.liveBuses.containsKey(route.routeNumber);
    final hasDelay = state.alerts.any(
      (a) =>
          a.routeNumber.toLowerCase() == route.routeNumber.toLowerCase() &&
          a.type == 'delay',
    );
    final firstStop =
        route.stops.isNotEmpty ? route.stops.first.name : 'Campus Main Gate';
    final lastStop = route.stops.isNotEmpty ? route.stops.last.name : route.name;
    final eta = route.stops.isNotEmpty ? route.stops.last.arrivalTime : '';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          state.tr('myUniBus'),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Your regular campus bus',
          style: TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
        const SizedBox(height: 14),

        // Bus summary card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: AppColors.activeTabFill,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.directions_bus_outlined,
                    color: AppColors.primaryGreen),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      route.routeNumber,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$firstStop → $lastStop',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isLive
                      ? AppColors.activeTabFill
                      : (hasDelay
                          ? AppColors.delayBadgeBg
                          : AppColors.activeTabFill),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isLive
                      ? '• Live'
                      : (hasDelay ? state.tr('delayed') : state.tr('onTime')),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isLive
                        ? AppColors.primaryGreen
                        : (hasDelay
                            ? AppColors.delayBadgeText
                            : AppColors.primaryGreen),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Details info card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              _InfoRow(
                icon: Icons.location_on_outlined,
                title: 'Boarding stop',
                subtitle: firstStop,
              ),
              const Divider(height: 20),
              _InfoRow(
                icon: Icons.flag_outlined,
                title: 'Drop-off stop',
                subtitle: lastStop,
              ),
              const Divider(height: 20),
              _InfoRow(
                icon: Icons.access_time_rounded,
                title: 'Bus timings',
                subtitle: route.timings.join(' • '),
              ),
              if (eta.isNotEmpty) ...[
                const Divider(height: 20),
                _InfoRow(
                  icon: Icons.schedule_outlined,
                  title: 'Estimated arrival',
                  subtitle: '$eta at $lastStop',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        ElevatedButton.icon(
          onPressed: () =>
              setState(() => _view = _BusSubView.liveTracking),
          icon: const Icon(Icons.my_location_rounded),
          label: Text(state.tr('liveTracking')),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => setState(() => _view = _BusSubView.details),
          icon: const Icon(Icons.alt_route_rounded),
          label: const Text('View route details'),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => _pickBus(state),
          child: const Text(
            'Change my bus',
            style: TextStyle(
              color: AppColors.primaryGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // RD-01 Route Details
  Widget _buildRouteDetails(AppState state, RouteModel route) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _BackButton(onTap: () => setState(() => _view = _BusSubView.overview)),
        const SizedBox(height: 10),
        const Text(
          'Route details',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${route.routeNumber} • ${route.name}',
          style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
        const SizedBox(height: 14),

        // Quick stats row
        Row(
          children: [
            _StatCard(value: '${route.stops.length} stops', label: 'Along route'),
            const SizedBox(width: 10),
            _StatCard(
              value: '${route.timings.length} trips',
              label: 'Daily schedule',
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Stop timeline card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: List.generate(route.stops.length, (i) {
              final stop = route.stops[i];
              final isFirst = i == 0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFirst ? AppColors.primaryGreen : Colors.white,
                        border:
                            Border.all(color: AppColors.primaryGreen, width: 3),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stop.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.textDark,
                            ),
                          ),
                          if (i == route.stops.length - 1)
                            const Text(
                              'Last stop',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      stop.arrivalTime,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),

        ElevatedButton.icon(
          onPressed: () =>
              setState(() => _view = _BusSubView.liveTracking),
          icon: const Icon(Icons.my_location_rounded),
          label: Text(state.tr('liveTracking')),
        ),
      ],
    );
  }

  // LT-01 Live Tracking & LT-04 Empty State
  Widget _buildLiveTracking(AppState state, RouteModel route) {
    final liveData = state.liveBuses[route.routeNumber];

    if (liveData == null ||
        liveData['lat'] == null ||
        liveData['lng'] == null) {
      // LT-04 Empty (bus not running)
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BackButton(
              onTap: () => setState(() => _view = _BusSubView.overview)),
          const SizedBox(height: 10),
          Text(
            state.tr('liveTracking'),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${route.routeNumber} • ${route.name}',
            style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: AppColors.activeTabFill,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_on_outlined,
                    size: 32,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  "${route.routeNumber} isn't running right now",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Live tracking works only while a trip is in progress. Next scheduled departures: ${route.timings.join(', ')}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () =>
                      setState(() => _view = _BusSubView.details),
                  child: const Text('View timetable'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // LT-01 Active Live Tracking Map
    final busLat = (liveData['lat'] as num).toDouble();
    final busLng = (liveData['lng'] as num).toDouble();
    final busPoint = LatLng(busLat, busLng);
    final timestampRaw = (liveData['timestamp'] ?? '').toString();
    final updatedTime = DateTime.tryParse(timestampRaw)?.toLocal();
    final timeStr = updatedTime != null
        ? '${updatedTime.hour.toString().padLeft(2, '0')}:${updatedTime.minute.toString().padLeft(2, '0')}:${updatedTime.second.toString().padLeft(2, '0')}'
        : 'Just now';

    final stopPoints =
        route.stops.map((s) => LatLng(s.lat, s.lng)).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _BackButton(onTap: () => setState(() => _view = _BusSubView.overview)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                state.tr('liveTracking'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.activeTabFill,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '• Live',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${route.routeNumber} • ${route.name}',
          style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
        const SizedBox(height: 12),

        // OpenStreetMap with flutter_map
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 290,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: busPoint,
                initialZoom: 13.5,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.unitransit.app',
                ),
                if (stopPoints.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: stopPoints,
                        strokeWidth: 4.5,
                        color: AppColors.primaryGreen,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    // Route stop markers
                    ...route.stops.map(
                      (s) => Marker(
                        point: LatLng(s.lat, s.lng),
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppColors.primaryGreen, width: 3),
                          ),
                        ),
                      ),
                    ),
                    // Live moving bus marker
                    Marker(
                      point: busPoint,
                      width: 48,
                      height: 48,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.accentGold, width: 3.5),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.directions_bus,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Live status card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${route.routeNumber} is currently active',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Last updated: $timeStr • Coords: ${busLat.toStringAsFixed(4)}, ${busLng.toStringAsFixed(4)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              if (route.stops.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Estimated arrival at ${route.stops.last.name}: ${route.stops.last.arrivalTime}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => setState(() => _view = _BusSubView.details),
          child: const Text('View timetable'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            color: AppColors.activeTabFill,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primaryGreen, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;

  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: InkWell(
        onTap: onTap,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chevron_left, color: AppColors.primaryGreen),
            Text(
              'Back',
              style: TextStyle(
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
