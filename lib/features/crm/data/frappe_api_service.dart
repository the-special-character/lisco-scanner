import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lisco_scanner/core/constants/api_constants.dart';

class DuplicateMatch {
  final String name;
  final Map<String, dynamic> summary;

  const DuplicateMatch({required this.name, required this.summary});
}

class UploadResult {
  final String fileUrl;
  const UploadResult(this.fileUrl);
}

class FrappeApiService {
  FrappeApiService({
    required FlutterSecureStorage storage,
  })  : _storage = storage,
        _dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
          ),
        );

  final FlutterSecureStorage _storage;
  final Dio _dio;

  Future<_AuthConfig> _auth() async {
    final baseUrl = await _storage.read(key: ApiConstants.storageBaseUrlKey);
    final apiKey = await _storage.read(key: ApiConstants.storageApiKeyKey);
    final apiSecret = await _storage.read(key: ApiConstants.storageApiSecretKey);
    if ((baseUrl ?? '').trim().isEmpty ||
        (apiKey ?? '').trim().isEmpty ||
        (apiSecret ?? '').trim().isEmpty) {
      throw StateError('Missing Frappe credentials. Configure Settings first.');
    }
    return _AuthConfig(
      baseUrl: baseUrl!.trim(),
      header: 'token ${apiKey!.trim()}:${apiSecret!.trim()}',
    );
  }

  Future<DuplicateMatch?> checkDuplicateLead({
    required String? email,
    required String? mobile,
    required String? name,
  }) async {
    final auth = await _auth();
    final endpoint = '${auth.baseUrl}${ApiConstants.leadEndpoint}';

    if ((email ?? '').trim().isNotEmpty) {
      final res = await _dio.get(
        endpoint,
        options: Options(headers: {'Authorization': auth.header}),
        queryParameters: {
          'filters': '[["email","=","${email!.trim()}"]]',
          'fields': '["name","lead_name","email","mobile_no","organization"]',
          'limit': 1,
        },
      );
      final data = (res.data['data'] as List?) ?? const [];
      if (data.isNotEmpty) {
        final row = data.first as Map<String, dynamic>;
        return DuplicateMatch(name: row['name'] as String, summary: row);
      }
    }

    if ((mobile ?? '').trim().isNotEmpty && (name ?? '').trim().isNotEmpty) {
      final res = await _dio.get(
        endpoint,
        options: Options(headers: {'Authorization': auth.header}),
        queryParameters: {
          'filters':
              '[["mobile_no","=","${mobile!.trim()}"],["lead_name","like","%${name!.trim()}%"]]',
          'fields': '["name","lead_name","email","mobile_no","organization"]',
          'limit': 1,
        },
      );
      final data = (res.data['data'] as List?) ?? const [];
      if (data.isNotEmpty) {
        final row = data.first as Map<String, dynamic>;
        return DuplicateMatch(name: row['name'] as String, summary: row);
      }
    }

    return null;
  }

  Future<DuplicateMatch?> checkDuplicateContact({
    required String? email,
    required String? mobile,
    required String? firstName,
  }) async {
    final auth = await _auth();
    final endpoint = '${auth.baseUrl}${ApiConstants.contactEndpoint}';

    if ((email ?? '').trim().isNotEmpty) {
      final res = await _dio.get(
        endpoint,
        options: Options(headers: {'Authorization': auth.header}),
        queryParameters: {
          'filters': '[["email_id","=","${email!.trim()}"]]',
          'fields': '["name","first_name","last_name","company_name"]',
          'limit': 1,
        },
      );
      final data = (res.data['data'] as List?) ?? const [];
      if (data.isNotEmpty) {
        final row = data.first as Map<String, dynamic>;
        return DuplicateMatch(name: row['name'] as String, summary: row);
      }
    }

    if ((mobile ?? '').trim().isNotEmpty && (firstName ?? '').trim().isNotEmpty) {
      final res = await _dio.get(
        endpoint,
        options: Options(headers: {'Authorization': auth.header}),
        queryParameters: {
          'filters':
              '[["mobile_no","=","${mobile!.trim()}"],["first_name","like","%${firstName!.trim()}%"]]',
          'fields': '["name","first_name","last_name","company_name"]',
          'limit': 1,
        },
      );
      final data = (res.data['data'] as List?) ?? const [];
      if (data.isNotEmpty) {
        final row = data.first as Map<String, dynamic>;
        return DuplicateMatch(name: row['name'] as String, summary: row);
      }
    }

    return null;
  }

  Future<UploadResult> uploadFile({
    required File file,
    required String filename,
    String? isPrivate,
  }) async {
    final auth = await _auth();
    final endpoint = '${auth.baseUrl}${ApiConstants.uploadEndpoint}';

    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path, filename: filename),
      'is_private': isPrivate,
    }..removeWhere((k, v) => v == null));

    final res = await _dio.post(
      endpoint,
      data: form,
      options: Options(headers: {'Authorization': auth.header}),
    );

    final message = res.data['message'];
    if (message is Map && message['file_url'] is String) {
      return UploadResult(message['file_url'] as String);
    }
    throw StateError('Unexpected upload response.');
  }

  Future<String> createLead(Map<String, dynamic> payload) async {
    final auth = await _auth();
    final endpoint = '${auth.baseUrl}${ApiConstants.leadEndpoint}';
    final res = await _dio.post(
      endpoint,
      data: payload,
      options: Options(headers: {'Authorization': auth.header}),
    );
    return (res.data['data']?['name'] as String?) ?? '';
  }

  Future<String> createContact(Map<String, dynamic> payload) async {
    final auth = await _auth();
    final endpoint = '${auth.baseUrl}${ApiConstants.contactEndpoint}';
    final res = await _dio.post(
      endpoint,
      data: payload,
      options: Options(headers: {'Authorization': auth.header}),
    );
    return (res.data['data']?['name'] as String?) ?? '';
  }

  Future<void> updateDoc({
    required String doctype,
    required String name,
    required Map<String, dynamic> payload,
  }) async {
    final auth = await _auth();
    final endpoint = '${auth.baseUrl}/api/resource/$doctype/$name';
    await _dio.put(
      endpoint,
      data: payload,
      options: Options(headers: {'Authorization': auth.header}),
    );
  }
}

class _AuthConfig {
  final String baseUrl;
  final String header;
  const _AuthConfig({required this.baseUrl, required this.header});
}

