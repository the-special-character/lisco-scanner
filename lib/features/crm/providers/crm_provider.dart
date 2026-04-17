import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lisco_scanner/features/crm/data/frappe_api_service.dart';
import 'package:lisco_scanner/features/settings/providers/settings_provider.dart';

final frappeApiServiceProvider = Provider<FrappeApiService>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return FrappeApiService(storage: storage);
});

