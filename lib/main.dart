import 'package:flutter/material.dart';

import 'app.dart';
import 'core/auth/auth_controller.dart';
import 'core/auth/token_store.dart';
import 'core/config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthController(
    baseUrl: AppConfig.apiBaseUrl,
    store: SecureTokenStore(),
  );
  runApp(AbgApp(auth: auth));
}
