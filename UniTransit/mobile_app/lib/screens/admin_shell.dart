import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/route_model.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/unitransit_logo.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tabIndex = 0;

  // Tab 1: Live GPS Share
  String _gpsRouteNumber = 'Route 3';
  bool _isSharing = false;
  bool _simulateMovement = true;
  Timer? _gpsTimer;
  int _simStep = 0;
  String _lastBroadcastText = 'Not sharing yet';

  // Tab 2: Push Alert
  String _alertType = 'delay';
  String _alertRoute = 'Route 3';
  final _reasonCtrl = TextEditingController(text: 'Traffic near Clock Tower');
  final _originalTimeCtrl = TextEditingController(text: '8:15 AM');
  final _newTimeCtrl = TextEditingController(text: '8:30 AM');
  final _nextBusCtrl = TextEditingController(text: '1:30 PM');
  bool _isPublishingAlert = false;

  // Tab 3: Manage Schedules
  final _routeNumCtrl = TextEditingController();
  final _routeNameCtrl = TextEditingController();
  final _timingsCtrl = TextEditingController(text: '8:30 AM, 2:00 PM');
  final _stopsCtrl =
      TextEditingController(text: 'Campus Main Gate, Canal Road, D-Ground');
  bool _isCreatingRoute = false;

  @override
  void dispose() {
    _gpsTimer?.cancel();
    _reasonCtrl.dispose();
    _originalTimeCtrl.dispose();
    _newTimeCtrl.dispose();
    _nextBusCtrl.dispose();
    _routeNumCtrl.dispose();
    _routeNameCtrl.dispose();
    _timingsCtrl.dispose();
    _stopsCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleGpsSharing() async {
    final state = context.read<AppState>();

    if (_isSharing) {
      _gpsTimer?.cancel();
      _gpsTimer = null;
      state.socket.emitEndTrip({'routeNumber': _gpsRouteNumber});
      setState(() {
        _isSharing = false;
        _lastBroadcastText = 'Stopped sharing for $_gpsRouteNumber';
      });
      return;
    }

    if (!_simulateMovement) {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please enable GPS/Location services on device.')),
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Location permission denied. Enable Simulate mode to test indoors.')),
          );
        }
        return;
      }
    }

    setState(() {
      _isSharing = true;
      _simStep = 0;
    });

    final selectedRoute = state.routes.firstWhere(
      (r) => r.routeNumber == _gpsRouteNumber,
      orElse: () => RouteModel(
        id: 'default',
        routeNumber: _gpsRouteNumber,
        name: _gpsRouteNumber,
        timings: const [],
        stops: [
          StopModel(
              name: 'Campus Main Gate',
              lat: 31.4815,
              lng: 73.0790,
              arrivalTime: '8:15 AM'),
          StopModel(
              name: 'Allied Mor',
              lat: 31.4250,
              lng: 73.0850,
              arrivalTime: '8:45 AM'),
        ],
        transferConnection: TransferConnectionModel(
          available: false,
          serviceName: '',
          transferStop: '',
          destination: '',
          note: '',
        ),
      ),
    );

    final startLat =
        selectedRoute.stops.isNotEmpty ? selectedRoute.stops.first.lat : 31.4815;
    final startLng =
        selectedRoute.stops.isNotEmpty ? selectedRoute.stops.first.lng : 73.0790;

    state.socket.emitStartTrip({
      'routeNumber': _gpsRouteNumber,
      'lat': startLat,
      'lng': startLng,
      'timestamp': DateTime.now().toIso8601String(),
    });

    await _emitLocationTick(selectedRoute);
    _gpsTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _emitLocationTick(selectedRoute);
    });
  }

  Future<void> _emitLocationTick(RouteModel route) async {
    final state = context.read<AppState>();
    double lat = 31.4815;
    double lng = 73.0790;
    double speed = 32;

    if (_simulateMovement) {
      final stops = route.stops;
      if (stops.length >= 2) {
        final totalSegments = stops.length - 1;
        final progress = (_simStep % (totalSegments * 4)) / 4.0;
        final segIdx = progress.floor().clamp(0, totalSegments - 1);
        final t = progress - segIdx;
        lat = stops[segIdx].lat + (stops[segIdx + 1].lat - stops[segIdx].lat) * t;
        lng = stops[segIdx].lng + (stops[segIdx + 1].lng - stops[segIdx].lng) * t;
      } else if (stops.isNotEmpty) {
        lat = stops.first.lat + (_simStep * 0.001);
        lng = stops.first.lng + (_simStep * 0.001);
      }
      _simStep++;
    } else {
      try {
        final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        lat = pos.latitude;
        lng = pos.longitude;
        speed = pos.speed;
      } catch (_) {
        return;
      }
    }

    final payload = {
      'routeNumber': _gpsRouteNumber,
      'lat': lat,
      'lng': lng,
      'speed': speed,
      'timestamp': DateTime.now().toIso8601String(),
    };
    state.socket.emitLocationUpdate(payload);

    if (mounted) {
      setState(() {
        _lastBroadcastText =
            '$_gpsRouteNumber @ ${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
      });
    }
  }

  Future<void> _publishAlert() async {
    final state = context.read<AppState>();
    setState(() => _isPublishingAlert = true);
    try {
      final title = _alertType == 'delay'
          ? '$_alertRoute Delayed (${_newTimeCtrl.text.trim()})'
          : '$_alertRoute (${_originalTimeCtrl.text.trim()}) Trip Cancelled';

      await state.api.createAlert(
        routeNumber: _alertRoute,
        type: _alertType,
        title: title,
        reason: _reasonCtrl.text.trim(),
        originalTime: _originalTimeCtrl.text.trim(),
        newTime: _alertType == 'delay' ? _newTimeCtrl.text.trim() : '',
        nextBus: _alertType == 'cancellation' ? _nextBusCtrl.text.trim() : '',
      );
      await state.refreshAlerts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alert published & broadcast live!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPublishingAlert = false);
    }
  }

  Future<void> _createRoute() async {
    final state = context.read<AppState>();
    final routeNum = _routeNumCtrl.text.trim();
    final routeName = _routeNameCtrl.text.trim();
    if (routeNum.isEmpty || routeName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter route number and name.')),
      );
      return;
    }

    setState(() => _isCreatingRoute = true);
    try {
      final timings = _timingsCtrl.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final stopNames = _stopsCtrl.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      final stops = List.generate(stopNames.length, (i) {
        return {
          'name': stopNames[i],
          'lat': 31.4815 - (i * 0.015),
          'lng': 73.0790 + (i * 0.008),
          'arrivalTime': timings.isNotEmpty ? timings.first : '8:30 AM',
        };
      });

      await state.api.createRoute(
        routeNumber: routeNum,
        name: routeName,
        timings: timings,
        stops: stops,
      );
      await state.refreshData();
      _routeNumCtrl.clear();
      _routeNameCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$routeNum added to MongoDB!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isCreatingRoute = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final routeNumbers = state.routes.isNotEmpty
        ? state.routes.map((r) => r.routeNumber).toList()
        : ['Route 3', 'Route 5', 'Route 7'];

    if (!routeNumbers.contains(_gpsRouteNumber)) {
      _gpsRouteNumber = routeNumbers.first;
    }
    if (!routeNumbers.contains(_alertRoute)) {
      _alertRoute = routeNumbers.first;
    }

    return Directionality(
      textDirection: state.textDirection,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // Admin Top Bar
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const UniTransitLogo(size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.tr('adminPanel'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          Text(
                            state.user?.uniId ?? 'ADMIN-01',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        _gpsTimer?.cancel();
                        state.logout();
                      },
                      icon: const Icon(Icons.logout, size: 18),
                      label: Text(state.tr('logout')),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _tabIndex,
                  children: [
                    _buildGpsTab(routeNumbers),
                    _buildAlertsTab(state, routeNumbers),
                    _buildSchedulesTab(state),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _tabIndex,
          selectedItemColor: AppColors.primaryGreen,
          unselectedItemColor: AppColors.textMuted,
          backgroundColor: AppColors.surface,
          onTap: (idx) => setState(() => _tabIndex = idx),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.gps_fixed),
              label: 'Live GPS Share',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.notifications_active_outlined),
              label: 'Push Alert',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.schedule_rounded),
              label: 'Manage Schedules',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGpsTab(List<String> routeNumbers) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Driver Live GPS Broadcast',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Broadcast live bus coordinates every 5 seconds to all connected students.',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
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
              const Text(
                'Select Bus Route',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _gpsRouteNumber,
                items: routeNumbers
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: _isSharing
                    ? null
                    : (val) {
                        if (val != null) setState(() => _gpsRouteNumber = val);
                      },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Simulate Bus Movement',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Test live map movement indoors without walking outside',
                  style: TextStyle(fontSize: 12),
                ),
                activeThumbColor: AppColors.primaryGreen,
                value: _simulateMovement,
                onChanged: _isSharing
                    ? null
                    : (val) => setState(() => _simulateMovement = val),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _isSharing ? AppColors.errorRed : AppColors.primaryGreen,
                  minimumSize: const Size(double.infinity, 56),
                ),
                onPressed: _toggleGpsSharing,
                icon: Icon(_isSharing ? Icons.stop_circle : Icons.play_arrow),
                label: Text(
                  _isSharing
                      ? 'Stop Sharing'
                      : 'Start Live Location Sharing',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _isSharing ? AppColors.activeTabFill : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(
                _isSharing ? Icons.sensors : Icons.sensors_off,
                color:
                    _isSharing ? AppColors.primaryGreen : AppColors.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _lastBroadcastText,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAlertsTab(AppState state, List<String> routeNumbers) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Push Travel Alert',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 12),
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
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Delay')),
                      selected: _alertType == 'delay',
                      onSelected: (_) => setState(() => _alertType = 'delay'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Cancellation')),
                      selected: _alertType == 'cancellation',
                      onSelected: (_) =>
                          setState(() => _alertType = 'cancellation'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _alertRoute,
                decoration: const InputDecoration(labelText: 'Route'),
                items: routeNumbers
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _alertRoute = val);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _reasonCtrl,
                decoration: const InputDecoration(labelText: 'Reason'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _originalTimeCtrl,
                decoration: const InputDecoration(labelText: 'Original Time'),
              ),
              const SizedBox(height: 10),
              if (_alertType == 'delay')
                TextField(
                  controller: _newTimeCtrl,
                  decoration: const InputDecoration(labelText: 'New Departure Time'),
                )
              else
                TextField(
                  controller: _nextBusCtrl,
                  decoration: const InputDecoration(labelText: 'Next Available Bus'),
                ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _isPublishingAlert ? null : _publishAlert,
                child: _isPublishingAlert
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Publish & Broadcast Alert'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Active Alerts',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        ...state.alerts.map(
          (a) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(a.title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${a.routeNumber} • ${a.reason}'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.errorRed),
                onPressed: () async {
                  await state.api.deleteAlert(a.id);
                  await state.refreshAlerts();
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSchedulesTab(AppState state) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Manage Routes & Schedules',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              TextField(
                controller: _routeNumCtrl,
                decoration: const InputDecoration(
                    labelText: 'Route Number (e.g. Route 9)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _routeNameCtrl,
                decoration: const InputDecoration(
                    labelText: 'Route Name (e.g. Campus - D-Ground)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _timingsCtrl,
                decoration: const InputDecoration(
                    labelText: 'Departure Timings (comma-separated)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _stopsCtrl,
                decoration: const InputDecoration(
                    labelText: 'Stops (comma-separated)'),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _isCreatingRoute ? null : _createRoute,
                child: _isCreatingRoute
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Save New Route to MongoDB'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Existing Routes',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        ...state.routes.map(
          (r) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.directions_bus_outlined,
                  color: AppColors.primaryGreen),
              title: Text('${r.routeNumber} • ${r.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  '${r.stops.length} stops • Timings: ${r.timings.join(', ')}'),
            ),
          ),
        ),
      ],
    );
  }
}
