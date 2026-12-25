import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/app_log.dart';
import '../core/auth/auth_controller.dart';
import '../core/config.dart';
import '../core/theme/abg_palette.dart';
import '../widgets/brand.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});

  final AuthController auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _username = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  String? _error;
  bool _busy = false;
  bool _obscure = true;

  String? _company;
  List<String> _companies = const ['ASKU'];
  bool _loadingCompanies = false;
  bool _companiesLoaded = false;
  Timer? _companiesRetry;
  int _companiesRetryAttempt = 0;

  /// Backoff for the company-list retry: 4s, 8s, 16s, then every 30s.
  static const List<Duration> _companiesRetryDelays = [
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 16),
    Duration(seconds: 30),
  ];

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  Future<void> _loadCompanies() async {
    if (_loadingCompanies) return;
    _loadingCompanies = true;
    List<CompanyInfo>? companies;
    try {
      companies = await widget.auth.loadCompanies();
    } finally {
      _loadingCompanies = false;
    }
    if (!mounted) return;
    if (companies == null || companies.isEmpty) {
      // Keep the current list and selection untouched; try again shortly.
      _scheduleCompaniesRetry();
      return;
    }

    _companiesRetry?.cancel();
    _companiesRetry = null;
    _companiesRetryAttempt = 0;
    _companiesLoaded = true;
    final titles = [for (final company in companies) company.title];
    setState(() {
      _companies = titles;
      if (_company == null || !titles.contains(_company)) {
        final preferred = widget.auth.preferredCompany;
        _company = preferred != null && titles.contains(preferred)
            ? preferred
            : titles.first;
      }
    });
  }

  /// Retries until the company list has loaded successfully at least once,
  /// backing off from 4s up to 30s so an offline server is not hammered.
  void _scheduleCompaniesRetry() {
    if (_companiesLoaded || _companiesRetry != null) return;
    final index = _companiesRetryAttempt < _companiesRetryDelays.length
        ? _companiesRetryAttempt
        : _companiesRetryDelays.length - 1;
    _companiesRetryAttempt++;
    _companiesRetry = Timer(_companiesRetryDelays[index], () {
      _companiesRetry = null;
      if (mounted) _loadCompanies();
    });
  }

  /// A tap on the selector retries immediately and restarts the backoff.
  void _onCompanySelectorTouched() {
    _companiesRetry?.cancel();
    _companiesRetry = null;
    _companiesRetryAttempt = 0;
    _loadCompanies();
  }

  @override
  void dispose() {
    _companiesRetry?.cancel();
    _username.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final username = _username.text.trim();
    final password = _password.text;
    final company = _company ?? _companies.first;
    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = 'Enter your username and password.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await widget.auth.signIn(
        username: username,
        password: password,
        company: company,
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error, stackTrace) {
      AppLog.error('Unexpected sign-in failure', error, stackTrace);
      if (mounted) {
        setState(() => _error = 'Sign in failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final palette = AbgColors.of(context);
    final text = KiteText.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? colors.background : const Color(0xFFFFFFFF),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? [palette.pageTop, palette.pageBottom]
                : const [
                    Color(0xFFFFFFFF),
                    Color(0xFFF3FBFA),
                    Color(0xFFE6F7F5),
                  ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -80,
              child: _Glow(
                color: palette.tealBright.withValues(alpha: dark ? 0.18 : 0.20),
                size: 280,
              ),
            ),
            Positioned(
              bottom: -110,
              left: -90,
              child: _Glow(
                color: palette.emerald.withValues(alpha: dark ? 0.14 : 0.12),
                size: 300,
              ),
            ),
            Positioned(
              top: 150,
              left: -110,
              child: _Glow(
                color: palette.teal.withValues(alpha: dark ? 0.12 : 0.10),
                size: 220,
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: KiteSpace.xl,
                    vertical: KiteSpace.xxl,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: AbgLogo(size: 68)),
                        const SizedBox(height: KiteSpace.lg),
                        Text(
                          AppConfig.appName,
                          style: text.h3.copyWith(
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Purchase order approval',
                          style: text.muted.copyWith(fontSize: 13.5),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: KiteSpace.xl),
                        Container(
                          padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                          decoration: BoxDecoration(
                            color: dark ? colors.card : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: dark
                                  ? colors.border
                                  : const Color(0xFFD9EFEC),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: dark
                                    ? palette.shadow
                                    : const Color(0x1F0D9488),
                                blurRadius: 44,
                                offset: const Offset(0, 22),
                                spreadRadius: -12,
                              ),
                              if (!dark)
                                const BoxShadow(
                                  color: Color(0x0D0F766E),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                  spreadRadius: -2,
                                ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  'Sign in',
                                  style: text.h4.copyWith(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Enter your credentials to continue',
                                style: text.muted.copyWith(fontSize: 13),
                              ),
                              const SizedBox(height: KiteSpace.xl),
                              if (_error != null) ...[
                                KiteAlert(
                                  title: _error!,
                                  tone: KiteTone.danger,
                                  icon: Icons.error_outline,
                                ),
                                const SizedBox(height: KiteSpace.lg),
                              ],
                              AutofillGroup(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    KiteField(
                                      label: 'Company',
                                      child: Listener(
                                        // Retry when the backend comes online
                                        // after the screen was opened.
                                        onPointerDown: (_) =>
                                            _onCompanySelectorTouched(),
                                        child: KiteSelect<String>(
                                          options: _companies,
                                          labelOf: (title) => title,
                                          value: _company ?? _companies.first,
                                          placeholder: 'Select company',
                                          onChanged: _busy
                                              ? null
                                              : (value) {
                                                  if (value == null) return;
                                                  setState(
                                                    () => _company = value,
                                                  );
                                                },
                                        ),
                                      ),
                                    ),
                                    KiteField(
                                      label: 'Username',
                                      child: KiteInput(
                                        controller: _username,
                                        keyboardType: TextInputType.text,
                                        textInputAction: TextInputAction.next,
                                        autofillHints: const [
                                          AutofillHints.username,
                                        ],
                                        enabled: !_busy,
                                        onSubmitted: (_) =>
                                            _passwordFocus.requestFocus(),
                                      ),
                                    ),
                                    KiteField(
                                      label: 'Password',
                                      child: KiteInput(
                                        controller: _password,
                                        obscure: _obscure,
                                        textInputAction: TextInputAction.done,
                                        autofillHints: const [
                                          AutofillHints.password,
                                        ],
                                        focusNode: _passwordFocus,
                                        enabled: !_busy,
                                        onSubmitted: (_) => _submit(),
                                        trailing: SizedBox(
                                          width: 28,
                                          height: 28,
                                          child: IconButton(
                                            tooltip: _obscure
                                                ? 'Show password'
                                                : 'Hide password',
                                            iconSize: 18,
                                            padding: EdgeInsets.zero,
                                            constraints:
                                                const BoxConstraints.tightFor(
                                                  width: 28,
                                                  height: 28,
                                                ),
                                            style: IconButton.styleFrom(
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                              minimumSize: const Size(28, 28),
                                              maximumSize: const Size(28, 28),
                                              padding: EdgeInsets.zero,
                                            ),
                                            color: colors.mutedForeground,
                                            icon: Icon(
                                              _obscure
                                                  ? Icons.visibility_outlined
                                                  : Icons
                                                        .visibility_off_outlined,
                                            ),
                                            onPressed: () => setState(
                                              () => _obscure = !_obscure,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: KiteSpace.sm),
                              KiteButton(
                                expands: true,
                                enabled: !_busy,
                                onPressed: _submit,
                                child: _busy
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: colors.primaryForeground,
                                        ),
                                      )
                                    : const Text('Sign in'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: KiteSpace.xl),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 13,
                              color: colors.mutedForeground,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'ABIG · Secure purchase order approval',
                                style: text.muted.copyWith(fontSize: 12),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A soft, blurred colour circle used as background depth on the login page.
class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 64, sigmaY: 64),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
