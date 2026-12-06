import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import 'offline_schedules_screen.dart';

class MyAccountScreen extends StatefulWidget {
  const MyAccountScreen({super.key});

  @override
  State<MyAccountScreen> createState() => _MyAccountScreenState();
}

class _MyAccountScreenState extends State<MyAccountScreen> {
  late TextEditingController _urlController;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: context.read<AppState>().baseUrl,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          state.tr('account'),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 14),

        // User info card (matches LS-03)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user?.uniId ?? '',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${user?.name ?? ''} • ${state.isAdmin ? state.tr('adminAccount') : state.tr('studentAccount')}',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Language switcher (matches LS-03)
        Text(
          state.tr('language'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: _LangOption(
                  label: 'English',
                  selected: !state.isUrdu,
                  onTap: () async {
                    await state.setLanguage('en');
                    if (mounted) {
                      setState(() {
                        _statusMessage = state.tr('langChangedMsg');
                      });
                    }
                  },
                ),
              ),
              Expanded(
                child: _LangOption(
                  label: 'اردو',
                  selected: state.isUrdu,
                  onTap: () async {
                    await state.setLanguage('ur');
                    if (mounted) {
                      setState(() {
                        _statusMessage = state.tr('langChangedMsg');
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Offline Bus Schedules Image Vault (OS-01..OS-04)
        const OfflineSchedulesSection(),
        const SizedBox(height: 18),

        // Configurable Backend URL
        Text(
          state.tr('serverUrl'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _urlController,
                decoration: const InputDecoration(
                  hintText: 'http://10.0.2.2:5000',
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 84,
              height: 50,
              child: ElevatedButton(
                onPressed: () async {
                  await state.setBaseUrl(_urlController.text);
                  if (mounted) {
                    setState(() {
                      _statusMessage = 'Saved: ${state.baseUrl}';
                    });
                  }
                },
                child: Text(state.tr('save')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Log out button
        OutlinedButton(
          onPressed: () => state.logout(),
          child: Text(state.tr('logout')),
        ),
        if (_statusMessage != null) ...[
          const SizedBox(height: 10),
          Text(
            _statusMessage!,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _LangOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LangOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textDark,
          ),
        ),
      ),
    );
  }
}
