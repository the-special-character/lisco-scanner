import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lisco_scanner/core/constants/api_constants.dart';

class SettingsState {
  final bool isLoading;
  final String? baseUrl;
  final String? apiKey;
  final String? apiSecret;

  const SettingsState({
    required this.isLoading,
    required this.baseUrl,
    required this.apiKey,
    required this.apiSecret,
  });

  bool get hasCredentials =>
      (baseUrl ?? '').trim().isNotEmpty &&
      (apiKey ?? '').trim().isNotEmpty &&
      (apiSecret ?? '').trim().isNotEmpty;

  SettingsState copyWith({
    bool? isLoading,
    String? baseUrl,
    String? apiKey,
    String? apiSecret,
  }) {
    return SettingsState(
      isLoading: isLoading ?? this.isLoading,
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
      apiSecret: apiSecret ?? this.apiSecret,
    );
  }
}

class SettingsController extends StateNotifier<SettingsState> {
  SettingsController(this._storage)
      : super(const SettingsState(
          isLoading: true,
          baseUrl: null,
          apiKey: null,
          apiSecret: null,
        )) {
    _load();
  }

  final FlutterSecureStorage _storage;

  Future<void> _load() async {
    final baseUrl = await _storage.read(key: ApiConstants.storageBaseUrlKey);
    final apiKey = await _storage.read(key: ApiConstants.storageApiKeyKey);
    final apiSecret = await _storage.read(key: ApiConstants.storageApiSecretKey);
    state = state.copyWith(
      isLoading: false,
      baseUrl: baseUrl,
      apiKey: apiKey,
      apiSecret: apiSecret,
    );
  }

  Future<void> saveCredentials({
    required String baseUrl,
    required String apiKey,
    required String apiSecret,
  }) async {
    state = state.copyWith(isLoading: true);
    await _storage.write(key: ApiConstants.storageBaseUrlKey, value: baseUrl);
    await _storage.write(key: ApiConstants.storageApiKeyKey, value: apiKey);
    await _storage.write(key: ApiConstants.storageApiSecretKey, value: apiSecret);
    state = state.copyWith(
      isLoading: false,
      baseUrl: baseUrl,
      apiKey: apiKey,
      apiSecret: apiSecret,
    );
  }
}

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

final settingsProvider =
    StateNotifierProvider<SettingsController, SettingsState>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return SettingsController(storage);
});

