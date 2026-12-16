import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/config.dart';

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

  /// Retries until the company list has loaded successfully at least once.
  void _scheduleCompaniesRetry() {
    if (_companiesLoaded || _companiesRetry != null) return;
    _companiesRetry = Timer(const Duration(seconds: 4), () {
      _companiesRetry = null;
      if (mounted) _loadCompanies();
    });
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
    } catch (_) {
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
    final text = KiteText.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(KiteSpace.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.change_history,
                  size: 34,
                  color: colors.primary,
                ),
                const SizedBox(height: KiteSpace.md),
                Text(
                  AppConfig.appName,
                  style: text.h3,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: KiteSpace.xxl),
                KiteCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Sign in',
                          style: text.h4,
                          textAlign: TextAlign.center,
                        ),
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
                                // Retry when the backend comes online after the
                                // screen was opened.
                                onPointerDown: (_) => _loadCompanies(),
                                child: KiteSelect<String>(
                                  options: _companies,
                                  labelOf: (title) => title,
                                  value: _company ?? _companies.first,
                                  placeholder: 'Select company',
                                  onChanged: _busy
                                      ? null
                                      : (value) {
                                          if (value == null) return;
                                          setState(() => _company = value);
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
                                autofillHints: const [AutofillHints.username],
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
                                autofillHints: const [AutofillHints.password],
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
                                    constraints: const BoxConstraints.tightFor(
                                      width: 28,
                                      height: 28,
                                    ),
                                    style: IconButton.styleFrom(
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      minimumSize: const Size(28, 28),
                                      maximumSize: const Size(28, 28),
                                      padding: EdgeInsets.zero,
                                    ),
                                    color: colors.mutedForeground,
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
