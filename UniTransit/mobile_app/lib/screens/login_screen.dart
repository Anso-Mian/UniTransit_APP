import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/unitransit_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _idController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _idInlineError;
  String? _bannerError;

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _fillDemo(String uniId, String password) {
    setState(() {
      _idController.text = uniId;
      _passwordController.text = password;
      _idInlineError = null;
      _bannerError = null;
    });
  }

  Future<void> _submit() async {
    final state = context.read<AppState>();
    final uniId = _idController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _idInlineError = null;
      _bannerError = null;
    });

    if (uniId.length < 4) {
      setState(() {
        _idInlineError = state.tr('idValidationError');
        _bannerError = state.tr('loginError');
      });
      return;
    }

    if (password.isEmpty) {
      setState(() {
        _bannerError = state.tr('passwordValidationError');
      });
      return;
    }

    final ok = await state.login(uniId, password);
    if (!ok && mounted) {
      setState(() {
        _bannerError = state.errorMessage ?? state.tr('loginError');
      });
    }
  }

  void _showServerDialog(BuildContext context, AppState state) {
    final controller = TextEditingController(text: state.baseUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(state.tr('serverUrl')),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'http://10.0.2.2:5000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              state.setBaseUrl(controller.text);
              Navigator.pop(ctx);
            },
            child: Text(state.tr('save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Directionality(
      textDirection: state.textDirection,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row: Logo + Title + EN|UR + Server settings
                Row(
                  children: [
                    const UniTransitLogo(size: 48),
                    const SizedBox(width: 12),
                    Text(
                      state.tr('appName'),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => state.toggleLanguage(),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.language,
                                size: 15, color: AppColors.textDark),
                            SizedBox(width: 4),
                            Text(
                              'EN | اردو',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.settings_outlined,
                          color: AppColors.textMuted),
                      tooltip: state.tr('serverUrl'),
                      onPressed: () => _showServerDialog(context, state),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  state.tr('loginSubtitle'),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),

                // L-03 Error Banner
                if (_bannerError != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.errorBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.errorRed,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _bannerError!,
                            style: const TextStyle(
                              color: AppColors.errorRed,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // University ID
                Text(
                  state.tr('universityId'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _idController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: '24F-0779',
                    errorText: _idInlineError,
                  ),
                ),
                if (_idInlineError == null) ...[
                  const SizedBox(height: 6),
                  Text(
                    state.tr('idFormatHint'),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Password
                Text(
                  state.tr('password'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: '••••••••',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                // Log in button
                ElevatedButton(
                  onPressed: state.isLoading ? null : _submit,
                  child: state.isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(state.tr('loginButton')),
                ),
                const SizedBox(height: 22),

                // One-tap demo fill buttons
                Text(
                  state.tr('quickDemoLabel'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _fillDemo('24F-0779', '123456'),
                        icon: const Icon(Icons.school_outlined, size: 18),
                        label: Text(
                          state.tr('studentDemo'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _fillDemo('ADMIN-01', 'admin123'),
                        icon: const Icon(Icons.admin_panel_settings_outlined,
                            size: 18),
                        label: Text(
                          state.tr('adminDemo'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
