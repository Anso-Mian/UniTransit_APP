import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'providers/app_state.dart';
import 'screens/admin_shell.dart';
import 'screens/login_screen.dart';
import 'screens/student_shell.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  await appState.init();

  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: const UniTransitApp(),
    ),
  );
}

class UniTransitApp extends StatelessWidget {
  const UniTransitApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return MaterialApp(
      title: 'UniTransit',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      locale: Locale(state.language),
      supportedLocales: const [
        Locale('en'),
        Locale('ur'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: _resolveHome(state),
    );
  }

  Widget _resolveHome(AppState state) {
    if (!state.isLoggedIn) {
      return const LoginScreen();
    }
    if (state.isAdmin) {
      return const AdminShell();
    }
    return const StudentShell();
  }
}
