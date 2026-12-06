import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/alert_model.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';

class TravelAlertsScreen extends StatefulWidget {
  const TravelAlertsScreen({super.key});

  @override
  State<TravelAlertsScreen> createState() => _TravelAlertsScreenState();
}

class _TravelAlertsScreenState extends State<TravelAlertsScreen> {
  AlertModel? _selectedAlert;
  bool _showAlternatives = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (_showAlternatives && _selectedAlert != null) {
      return _buildAlternativesView(state, _selectedAlert!);
    }

    if (_selectedAlert != null) {
      return _buildAlertDetail(state, _selectedAlert!);
    }

    // TA-01 Travel Alerts List
    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: state.refreshAlerts,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            state.tr('travelAlerts'),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 14),
          if (state.alerts.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.tr('noAlertsTitle'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.tr('noAlertsSub'),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            )
          else
            ...state.alerts.map((alert) {
              final isCancel = alert.type == 'cancellation';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () => setState(() => _selectedAlert = alert),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                alert.routeNumber,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isCancel
                                    ? AppColors.errorBg
                                    : AppColors.delayBadgeBg,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                isCancel
                                    ? state.tr('cancelled')
                                    : state.tr('delayed'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isCancel
                                      ? AppColors.errorRed
                                      : AppColors.delayBadgeText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          alert.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (alert.reason.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            alert.reason,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  // DN-01 / CN-01 Alert Detail
  Widget _buildAlertDetail(AppState state, AlertModel alert) {
    final isCancel = alert.type == 'cancellation';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: InkWell(
            onTap: () => setState(() => _selectedAlert = null),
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
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color:
                      isCancel ? AppColors.errorBg : AppColors.delayBadgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isCancel ? state.tr('cancelled') : state.tr('delayed'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isCancel
                        ? AppColors.errorRed
                        : AppColors.delayBadgeText,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                alert.routeNumber,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                alert.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              if (alert.reason.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Reason: ${alert.reason}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
              if (!isCancel && alert.newTime.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'New departure: ${alert.newTime}${alert.originalTime.isNotEmpty ? ' (was ${alert.originalTime})' : ''}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
              if (isCancel && alert.nextBus.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Next available bus: ${alert.nextBus}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => setState(() => _showAlternatives = true),
                child: Text(state.tr('seeAlternativeRoutes')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // AR-01 Alternative Routes
  Widget _buildAlternativesView(AppState state, AlertModel alert) {
    final alts = state.routes
        .where((r) =>
            r.routeNumber.toLowerCase() != alert.routeNumber.toLowerCase())
        .toList();
    final list = alts.isNotEmpty ? alts : state.routes;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: InkWell(
            onTap: () => setState(() => _showAlternatives = false),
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
        ),
        const SizedBox(height: 14),
        Text(
          state.tr('alternativeRoutes'),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 12),
        ...list.map(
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
