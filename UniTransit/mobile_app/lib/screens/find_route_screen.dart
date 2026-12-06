import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/route_model.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';

class FindRouteScreen extends StatefulWidget {
  final String initialQuery;

  const FindRouteScreen({super.key, this.initialQuery = ''});

  @override
  State<FindRouteScreen> createState() => _FindRouteScreenState();
}

class _FindRouteScreenState extends State<FindRouteScreen> {
  String _selectedFrom = 'Campus Main Gate';
  final _toController = TextEditingController();
  bool _hasSearched = false;
  bool _isSearching = false;
  bool _showAlternatives = false;
  List<Map<String, dynamic>> _matches = [];
  List<String> _nearestStops = [];

  static const List<String> _popularDestinations = [
    'Allied Mor',
    'GTS Bus Station',
    'Nashatabad',
    'Clock Tower',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.isNotEmpty) {
      _toController.text = widget.initialQuery;
      WidgetsBinding.instance.addPostFrameCallback((_) => _runSearch());
    }
  }

  @override
  void didUpdateWidget(covariant FindRouteScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery.isNotEmpty &&
        widget.initialQuery != oldWidget.initialQuery) {
      _toController.text = widget.initialQuery;
      _runSearch();
    }
  }

  @override
  void dispose() {
    _toController.dispose();
    super.dispose();
  }

  List<String> _collectAllStops(List<RouteModel> routes) {
    final set = <String>{
      'Campus Main Gate',
      'Campus Back Gate',
      'Allied Mor',
      'Canal Road',
      'Kohinoor',
      'GTS Bus Station',
      'Sargodha Road',
      'Nashatabad',
    };
    for (final r in routes) {
      for (final s in r.stops) {
        set.add(s.name);
      }
    }
    return set.toList();
  }

  Future<void> _runSearch() async {
    final state = context.read<AppState>();
    final to = _toController.text.trim();
    setState(() {
      _isSearching = true;
      _hasSearched = true;
      _showAlternatives = false;
    });

    try {
      final result = await state.api.searchRoutes(from: _selectedFrom, to: to);
      final rawMatches = (result['matches'] as List<dynamic>?) ?? [];
      final rawAlts = (result['alternatives'] as List<dynamic>?) ?? [];
      final altStops = <String>{};
      for (final a in rawAlts) {
        if (a is Map && a['stops'] is List) {
          for (final s in (a['stops'] as List)) {
            altStops.add(s.toString());
          }
        }
      }
      if (mounted) {
        setState(() {
          _matches = rawMatches
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _nearestStops = altStops.toList();
          _isSearching = false;
        });
      }
    } catch (_) {
      // Offline fallback using cached routes
      final fromLower = _selectedFrom.toLowerCase();
      final toLower = to.toLowerCase();
      final localMatches = <Map<String, dynamic>>[];

      for (final r in state.routes) {
        final fromIdx =
            r.stops.indexWhere((s) => s.name.toLowerCase().contains(fromLower));
        if (fromIdx == -1) continue;

        final toIdx = toLower.isEmpty
            ? r.stops.length - 1
            : r.stops.indexWhere(
                (s) => s.name.toLowerCase().contains(toLower),
                fromIdx,
              );
        if (toIdx != -1) {
          localMatches.add({
            'route': {
              '_id': r.id,
              'routeNumber': r.routeNumber,
              'name': r.name,
              'timings': r.timings,
              'stops': r.stops
                  .map((s) => {
                        'name': s.name,
                        'lat': s.lat,
                        'lng': s.lng,
                        'arrivalTime': s.arrivalTime,
                      })
                  .toList(),
            },
            'boardingStop': {
              'name': r.stops[fromIdx].name,
              'arrivalTime': r.stops[fromIdx].arrivalTime,
            },
            'dropoffStop': {
              'name': r.stops[toIdx].name,
              'arrivalTime': r.stops[toIdx].arrivalTime,
            },
            'transferRequired': false,
          });
        } else if (r.transferConnection.available &&
            r.transferConnection.destination.toLowerCase().contains(toLower)) {
          localMatches.add({
            'route': {
              '_id': r.id,
              'routeNumber': r.routeNumber,
              'name': r.name,
              'timings': r.timings,
              'stops': r.stops
                  .map((s) => {
                        'name': s.name,
                        'lat': s.lat,
                        'lng': s.lng,
                        'arrivalTime': s.arrivalTime,
                      })
                  .toList(),
            },
            'boardingStop': {
              'name': r.stops[fromIdx].name,
              'arrivalTime': r.stops[fromIdx].arrivalTime,
            },
            'dropoffStop': {
              'name': r.transferConnection.transferStop,
              'arrivalTime': r.stops.last.arrivalTime,
            },
            'transferRequired': true,
            'transferConnection': {
              'available': true,
              'serviceName': r.transferConnection.serviceName,
              'transferStop': r.transferConnection.transferStop,
              'destination': r.transferConnection.destination,
              'note': r.transferConnection.note,
            },
          });
        }
      }

      if (mounted) {
        setState(() {
          _matches = localMatches;
          _nearestStops = _collectAllStops(state.routes).take(4).toList();
          _isSearching = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final stops = _collectAllStops(state.routes);
    if (!stops.contains(_selectedFrom)) {
      stops.insert(0, _selectedFrom);
    }

    if (_showAlternatives) {
      return _buildAlternativesView(state);
    }

    if (_hasSearched && !_isSearching) {
      return _buildSearchResults(state);
    }

    // R-01 / D-01 Search Form
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          state.tr('findRoute'),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          state.tr('from'),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _selectedFrom,
          decoration: const InputDecoration(),
          items: stops
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedFrom = val);
          },
        ),
        const SizedBox(height: 14),
        Text(
          state.tr('to'),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _toController,
          onSubmitted: (_) => _runSearch(),
          decoration: InputDecoration(
            hintText: state.tr('searchStopHint'),
            prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
            suffixIcon: _toController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () => setState(() => _toController.clear()),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _isSearching ? null : _runSearch,
          child: _isSearching
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.4, color: Colors.white),
                )
              : Text(state.tr('findRoute')),
        ),
        const SizedBox(height: 22),
        Text(
          state.tr('popularDestinations'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 10),
        ..._popularDestinations.map(
          (dest) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () {
                _toController.text = dest;
                _runSearch();
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dest,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.tr('stop'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResults(AppState state) {
    if (_matches.isEmpty) {
      // NR-01 No route found
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BackLink(
            onTap: () => setState(() => _hasSearched = false),
          ),
          const SizedBox(height: 36),
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: AppColors.activeTabFill,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cancel_outlined,
                size: 34,
                color: AppColors.primaryGreen,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            state.tr('noRouteFound'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            state.tr('noRouteFoundSub'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => setState(() => _hasSearched = false),
            child: Text(state.tr('tryAgain')),
          ),
          if (_nearestStops.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              state.tr('nearestStops'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _nearestStops
                  .map(
                    (stop) => ActionChip(
                      label: Text(stop),
                      onPressed: () {
                        _toController.text = stop;
                        _runSearch();
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _BackLink(
          onTap: () => setState(() => _hasSearched = false),
        ),
        const SizedBox(height: 12),
        ..._matches.map((match) => _buildMatchCard(state, match)),
      ],
    );
  }

  Widget _buildMatchCard(AppState state, Map<String, dynamic> match) {
    final routeMap = Map<String, dynamic>.from(match['route'] as Map);
    final route = RouteModel.fromJson(routeMap);
    final boarding = match['boardingStop'] as Map?;
    final dropoff = match['dropoffStop'] as Map?;
    final transferRequired = match['transferRequired'] == true;
    final transfer = match['transferConnection'] as Map?;

    final hasDelay = state.alerts.any(
      (a) =>
          a.routeNumber.toLowerCase() == route.routeNumber.toLowerCase() &&
          a.type == 'delay',
    );
    final isSaved = state.isRouteSaved(route.routeNumber);
    final nextDeparture = route.timings.isNotEmpty
        ? route.timings.first
        : (boarding?['arrivalTime'] ?? '').toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 14),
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
                    child: Text(
                      transferRequired
                          ? '${route.routeNumber} + ${transfer?['serviceName'] ?? 'Transfer'}'
                          : '${route.routeNumber} → ${dropoff?['name'] ?? route.name}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: hasDelay
                          ? AppColors.delayBadgeBg
                          : AppColors.activeTabFill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      hasDelay ? state.tr('delayed') : state.tr('onTime'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: hasDelay
                            ? AppColors.delayBadgeText
                            : AppColors.primaryGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${state.tr('departs')} $nextDeparture • ${route.stops.length} stops',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),

              // Stops timeline (RR-01)
              ...route.stops.map(
                (stop) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.primaryGreen, width: 3),
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          stop.name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                stop.name == dropoff?['name']
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      Text(
                        stop.arrivalTime,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // CJ-01 / M-01 / G-01 Combined Journey Transfer Card
              if (transferRequired && transfer != null) ...[
                const Divider(height: 22),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.softGreenSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.transfer_within_a_station,
                          color: AppColors.primaryGreen, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${state.tr('transferAt')} ${transfer['transferStop'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${transfer['serviceName'] ?? ''} → ${transfer['destination'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                            if ((transfer['note'] ?? '').toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  transfer['note'].toString(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Save route button (SR-01)
        ElevatedButton.icon(
          onPressed: () async {
            await state.toggleSavedRoute(route.routeNumber);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isSaved
                        ? 'Removed ${route.routeNumber} from saved routes'
                        : 'Saved ${route.routeNumber} to your routes',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
          icon: Icon(
            isSaved ? Icons.bookmark_added : Icons.bookmark_border_rounded,
          ),
          label: Text(
            isSaved ? state.tr('routeSaved') : state.tr('saveRoute'),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => setState(() => _showAlternatives = true),
          child: Text(state.tr('alternativeRoutes')),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _buildAlternativesView(AppState state) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _BackLink(onTap: () => setState(() => _showAlternatives = false)),
        const SizedBox(height: 12),
        Text(
          state.tr('alternativeRoutes'),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 12),
        ...state.routes.map(
          (r) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.directions_bus_outlined,
                    color: AppColors.primaryGreen),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${r.routeNumber} → ${r.name}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${state.tr('departs')} ${r.timings.join(', ')}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.activeTabFill,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    state.tr('onTime'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BackLink extends StatelessWidget {
  final VoidCallback onTap;

  const _BackLink({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: InkWell(
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Row(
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
      ),
    );
  }
}
