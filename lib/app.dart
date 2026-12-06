import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:kite_ui/kite_ui.dart';
import 'package:kite_ui/shadcn.dart';

import 'core/auth/auth_controller.dart';
import 'core/config.dart';
import 'core/theme/app_theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';

class AbgApp extends StatefulWidget {
  const AbgApp({super.key, required this.auth});

  final AuthController auth;

  @override
  State<AbgApp> createState() => _AbgAppState();
}

class _AbgAppState extends State<AbgApp> {
  ThemeMode _mode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    widget.auth.restore();
  }

  void _toggleTheme(Brightness current) {
    setState(() {
      _mode = current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.auth,
      builder: (context, _) => ShadApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AbgTheme.light(),
        darkTheme: AbgTheme.dark(),
        themeMode: _mode,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: switch (widget.auth.status) {
          AuthStatus.restoring => const _SplashScreen(),
          AuthStatus.signedOut => LoginScreen(auth: widget.auth),
          AuthStatus.signedIn => HomeShell(
            auth: widget.auth,
            onToggleTheme: _toggleTheme,
          ),
        },
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.change_history, size: 42, color: colors.primary),
            const SizedBox(height: KiteSpace.md),
            Text(AppConfig.appName, style: text.h4),
            const SizedBox(height: KiteSpace.xl),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
