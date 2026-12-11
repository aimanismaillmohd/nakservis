import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import 'app.dart';

/// API address. Override with `--dart-define=API_BASE_URL=…`
/// (Android emulator: http://10.0.2.2:8000/api/v1).
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://127.0.0.1:8000/api/v1');

void main() {
  final api = ApiClient(baseUrl: apiBaseUrl);
  final session = Session(
    api: api,
    tokens: SecureTokenStore(),
    role: 'supplier',
    deviceName: 'NAKservis Supplier (${kIsWeb ? 'web' : defaultTargetPlatform.name})',
  );
  runApp(SupplierApp(services: AppServices.live(api, session)));
  session.restore();
}
