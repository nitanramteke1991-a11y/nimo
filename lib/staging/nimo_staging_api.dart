import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

const String nimoExpectedRole = String.fromEnvironment('NIMO_EXPECTED_ROLE');
const String nimoStagingApiBase = String.fromEnvironment(
  'NIMO_API_BASE_URL',
  defaultValue: 'https://nimo-staging-api.nitanramteke1991.workers.dev',
);

class NimoApiException implements Exception {
  const NimoApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class NimoStagingApi {
  NimoStagingApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Uri _uri(String path) {
    final base = Uri.tryParse(nimoStagingApiBase);
    if (base == null ||
        base.scheme != 'https' ||
        base.host != 'nimo-staging-api.nitanramteke1991.workers.dev') {
      throw const NimoApiException('Staging API configuration is invalid.');
    }
    return base.replace(
      path: '/api/v1$path',
      query: null,
      fragment: null,
    );
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    }

    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    }

    final uri = _uri(path);
    final headers = <String, String>{
      'authorization': 'Bearer $token',
      'accept': 'application/json',
      if (body != null) 'content-type': 'application/json',
    };

    late http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: headers);
          break;
        case 'POST':
          response = await _client.post(uri, headers: headers, body: jsonEncode(body));
          break;
        case 'PUT':
          response = await _client.put(uri, headers: headers, body: jsonEncode(body));
          break;
        case 'PATCH':
          response = await _client.patch(uri, headers: headers, body: jsonEncode(body));
          break;
        default:
          throw const NimoApiException('Unsupported API request.');
      }
    } catch (error) {
      if (error is NimoApiException) rethrow;
      throw const NimoApiException('सर्व्हरशी संपर्क होत नाही. इंटरनेट तपासा.');
    }

    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      payload = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      throw const NimoApiException('सर्व्हरकडून चुकीचा प्रतिसाद मिळाला.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'];
      final message = error is Map && error['message'] is String
          ? error['message'] as String
          : 'विनंती पूर्ण झाली नाही.';
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    return payload;
  }

  Future<Set<String>> getMyRoles() async {
    final payload = await _request('GET', '/me');
    final data = payload['data'];
    if (data is! Map || data['roles'] is! List) {
      throw const NimoApiException('भूमिकेची माहिती मिळाली नाही.');
    }
    return (data['roles'] as List).whereType<String>().toSet();
  }

  Future<List<Map<String, dynamic>>> getManagerOperators() async {
    final payload = await _request('GET', '/manager-operators');
    final data = payload['data'];
    if (data is! List) {
      throw const NimoApiException('Manager/Operator यादी मिळाली नाही.');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getAdminManagerOperatorInvites() async {
    final payload = await _request('GET', '/admin/manager-operators');
    final data = payload['data'];
    if (data is! List) throw const NimoApiException('Manager/Operator यादी मिळाली नाही.');
    return data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<void> addManagerOperator({
    required String name,
    required String phone,
    required String email,
  }) async {
    await _request(
      'POST',
      '/admin/manager-operators',
      body: <String, dynamic>{'name': name, 'phone': phone, 'email': email},
    );
  }

  Future<void> assignApplication(String applicationId, String managerOperatorId) async {
    await _request(
      'PUT',
      '/applications/${Uri.encodeComponent(applicationId)}',
      body: <String, dynamic>{'managerOperatorId': managerOperatorId},
    );
  }

  Future<List<Map<String, dynamic>>> getCatalog(String kind) async {
    if (!['services', 'categories'].contains(kind)) {
      throw const NimoApiException('अवैध व्यवस्थापन प्रकार.');
    }
    final payload = await _request('GET', '/admin/$kind');
    final data = payload['data'];
    if (data is! List) throw const NimoApiException('माहिती मिळाली नाही.');
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> saveCatalogRecord(
    String kind,
    String id,
    Map<String, dynamic> record,
  ) async {
    if (!['services', 'categories'].contains(kind)) {
      throw const NimoApiException('अवैध व्यवस्थापन प्रकार.');
    }
    await _request(
      'PUT',
      '/admin/$kind/${Uri.encodeComponent(id)}',
      body: record,
    );
  }

  Future<Map<String, dynamic>> uploadCatalogMedia(
    String kind,
    String recordId,
    Uint8List bytes,
    String contentType,
  ) async {
    if (!['services', 'categories'].contains(kind)) {
      throw const NimoApiException('अवैध व्यवस्थापन प्रकार.');
    }
    if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
      throw const NimoApiException('फाईल 10 MB पेक्षा लहान असावी.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    late http.Response response;
    try {
      response = await _client.put(
        _uri('/admin/$kind/${Uri.encodeComponent(recordId)}/media'),
        headers: {
          'authorization': 'Bearer $token',
          'content-type': contentType,
          'content-length': bytes.length.toString(),
          'accept': 'application/json',
        },
        body: bytes,
      );
    } catch (_) {
      throw const NimoApiException('फाईल अपलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      payload = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      throw const NimoApiException('सर्व्हरकडून चुकीचा प्रतिसाद मिळाला.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'];
      final message = error is Map && error['message'] is String
          ? error['message'] as String
          : 'फाईल अपलोड झाली नाही.';
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('अपलोडची माहिती मिळाली नाही.');
    return Map<String, dynamic>.from(data);
  }

  Future<Uint8List> downloadCatalogMedia(
    String kind,
    String recordId,
    String storageKey,
  ) async {
    if (!['services', 'categories'].contains(kind)) {
      throw const NimoApiException('अवैध व्यवस्थापन प्रकार.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    final uri = _uri('/admin/$kind/${Uri.encodeComponent(recordId)}/media')
        .replace(queryParameters: {'key': storageKey});
    late http.Response response;
    try {
      response = await _client.get(uri, headers: {
        'authorization': 'Bearer $token',
        'accept': 'application/octet-stream',
      });
    } catch (_) {
      throw const NimoApiException('फाईल डाउनलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'फाईल डाउनलोड करता आली नाही.';
      try {
        final payload = jsonDecode(response.body);
        final error = payload is Map ? payload['error'] : null;
        if (error is Map && error['message'] is String) message = error['message'] as String;
      } catch (_) {}
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    return response.bodyBytes;
  }

  Future<List<Map<String, dynamic>>> getAdminContent(String collection) async {
    const allowed = ['news', 'newsBanners', 'banners', 'bannerCategories', 'homeHeading', 'app_config', 'homeSections', 'liveChannels', 'governmentResolutions', 'offlineForms', 'shortVideos', 'officialWebsites', 'subscriptionPlans', 'supportPages', 'referralSettings'];
    if (!allowed.contains(collection)) {
      throw const NimoApiException('अवैध Content प्रकार.');
    }
    final payload = await _request('GET', '/admin/content/$collection');
    final data = payload['data'];
    if (data is! List) throw const NimoApiException('Content यादी मिळाली नाही.');
    return data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<Map<String, dynamic>> getAdminContentRecord(String collection, String id) async {
    const allowed = ['news', 'newsBanners', 'banners', 'bannerCategories', 'homeHeading', 'app_config', 'homeSections', 'liveChannels', 'governmentResolutions', 'offlineForms', 'shortVideos', 'officialWebsites', 'subscriptionPlans', 'supportPages', 'referralSettings'];
    if (!allowed.contains(collection)) {
      throw const NimoApiException('अवैध Content प्रकार.');
    }
    final payload = await _request('GET', '/admin/content/$collection/${Uri.encodeComponent(id)}');
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('Content record मिळाला नाही.');
    return Map<String, dynamic>.from(data);
  }

  Future<void> saveAdminContent(String collection, String id, Map<String, dynamic> payload) async {
    const allowed = ['news', 'newsBanners', 'banners', 'bannerCategories', 'homeHeading', 'app_config', 'homeSections', 'liveChannels', 'governmentResolutions', 'offlineForms', 'shortVideos', 'officialWebsites', 'subscriptionPlans', 'supportPages', 'referralSettings'];
    if (!allowed.contains(collection)) {
      throw const NimoApiException('अवैध Content प्रकार.');
    }
    await _request(
      'PUT',
      '/admin/content/$collection/${Uri.encodeComponent(id)}',
      body: <String, dynamic>{'payload': payload},
    );
  }

  Future<List<Map<String, dynamic>>> getCustomerContent(String collection) async {
    const allowed = [
      'homeSections', 'banners', 'news', 'newsBanners', 'liveChannels',
      'governmentResolutions', 'offlineForms', 'shortVideos', 'officialWebsites',
      'homeHeading', 'bannerCategories', 'app_config', 'subscriptionPlans',
      'supportPages', 'referralSettings'
    ];
    if (!allowed.contains(collection)) {
      throw const NimoApiException('अवैध Content प्रकार.');
    }
    final payload = await _request('GET', '/content/$collection');
    final data = payload['data'];
    if (data is! List) throw const NimoApiException('माहिती मिळाली नाही.');
    return data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<Map<String, dynamic>> getMySubscription() async {
    final payload = await _request('GET', '/subscriptions/me');
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('Subscription माहिती मिळाली नाही.');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> activateFreeSubscription(String planId) async {
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,120}$').hasMatch(planId)) {
      throw const NimoApiException('अवैध Subscription Plan.');
    }
    final payload = await _request(
      'POST',
      '/subscriptions/free-activate',
      body: <String, dynamic>{'planId': planId},
    );
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('Subscription सक्रिय झाले नाही.');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> uploadAdminShortVideo(
    String recordId,
    Uint8List bytes,
    String fileName,
  ) async {
    if (bytes.length < 12 || bytes.length > 50 * 1024 * 1024) {
      throw const NimoApiException('व्हिडिओ 50 MB पेक्षा लहान MP4 असावा.');
    }
    if (String.fromCharCodes(bytes.sublist(4, 8)) != 'ftyp') {
      throw const NimoApiException('फक्त वैध MP4 व्हिडिओ अपलोड करा.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    late http.Response response;
    try {
      response = await _client.put(
        _uri('/admin/content/shortVideos/\${Uri.encodeComponent(recordId)}/video'),
        headers: {
          'authorization': 'Bearer $token',
          'content-type': 'video/mp4',
          'content-length': bytes.length.toString(),
          'x-file-name': fileName,
          'accept': 'application/json',
        },
        body: bytes,
      );
    } catch (_) {
      throw const NimoApiException('व्हिडिओ अपलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      payload = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      throw const NimoApiException('सर्व्हरकडून चुकीचा प्रतिसाद मिळाला.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'];
      final message = error is Map && error['message'] is String ? error['message'] as String : 'व्हिडिओ अपलोड झाला नाही.';
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('अपलोडची माहिती मिळाली नाही.');
    return Map<String, dynamic>.from(data);
  }

  Uri customerShortVideoUri(String recordId) =>
      _uri('/content/shortVideos/${Uri.encodeComponent(recordId)}/video');

  Future<Map<String, String>> customerVideoHeaders() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    return {'authorization': 'Bearer $token'};
  }

  Future<Map<String, dynamic>> uploadAdminContentPdf(
    String collection,
    String recordId,
    Uint8List bytes,
    String fileName,
  ) async {
    if (!['governmentResolutions', 'offlineForms'].contains(collection)) {
      throw const NimoApiException('अवैध PDF प्रकार.');
    }
    if (bytes.length < 5 || bytes.length > 15 * 1024 * 1024) {
      throw const NimoApiException('PDF फाईल 15 MB पेक्षा लहान असावी.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    late http.Response response;
    try {
      response = await _client.put(
        _uri('/admin/content/$collection/${Uri.encodeComponent(recordId)}/pdf'),
        headers: {
          'authorization': 'Bearer $token',
          'content-type': 'application/pdf',
          'content-length': bytes.length.toString(),
          'x-file-name': fileName,
          'accept': 'application/json',
        },
        body: bytes,
      );
    } catch (_) {
      throw const NimoApiException('PDF अपलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      payload = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      throw const NimoApiException('सर्व्हरकडून चुकीचा प्रतिसाद मिळाला.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'];
      final message = error is Map && error['message'] is String ? error['message'] as String : 'PDF अपलोड झाली नाही.';
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('अपलोडची माहिती मिळाली नाही.');
    return Map<String, dynamic>.from(data);
  }

  Future<Uint8List> downloadCustomerContentPdf(String collection, String recordId) async {
    if (!['governmentResolutions', 'offlineForms'].contains(collection)) {
      throw const NimoApiException('अवैध PDF प्रकार.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    late http.Response response;
    try {
      response = await _client.get(
        _uri('/content/$collection/${Uri.encodeComponent(recordId)}/pdf'),
        headers: {'authorization': 'Bearer $token', 'accept': 'application/pdf'},
      );
    } catch (_) {
      throw const NimoApiException('PDF डाउनलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'PDF उपलब्ध नाही.';
      try {
        final decoded = jsonDecode(response.body);
        final error = decoded is Map ? decoded['error'] : null;
        if (error is Map && error['message'] is String) message = error['message'] as String;
      } catch (_) {}
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    if (response.bodyBytes.length < 5 || String.fromCharCodes(response.bodyBytes.take(5)) != '%PDF-') {
      throw const NimoApiException('सर्व्हरकडून वैध PDF मिळाली नाही.');
    }
    return response.bodyBytes;
  }

  Future<List<Map<String, dynamic>>> getCustomerCatalog(String kind) async {
    if (!['services', 'categories'].contains(kind)) {
      throw const NimoApiException('अवैध सेवा प्रकार.');
    }
    final payload = await _request('GET', '/catalog/$kind');
    final data = payload['data'];
    if (data is! List) throw const NimoApiException('सेवेची माहिती मिळाली नाही.');
    return data.whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> createCustomerApplication({
    required String serviceId,
    required List<Map<String, dynamic>> formData,
  }) async {
    final payload = await _request(
      'POST',
      '/applications',
      body: <String, dynamic>{
        'serviceId': serviceId,
        'formData': formData,
      },
    );
    final data = payload['data'];
    if (data is! Map) {
      throw const NimoApiException('अर्ज तयार झाल्याची माहिती मिळाली नाही.');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<List<Map<String, dynamic>>> getApplications() async {
    final payload = await _request('GET', '/applications');
    final data = payload['data'];
    if (data is! List) {
      throw const NimoApiException('अर्जांची माहिती मिळाली नाही.');
    }
    return data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<Map<String, dynamic>> getApplication(String id) async {
    final payload = await _request('GET', '/applications/${Uri.encodeComponent(id)}');
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('अर्ज सापडला नाही.');
    return Map<String, dynamic>.from(data);
  }

  Future<void> updateStatus(String id, String status) async {
    await _request(
      'PATCH',
      '/applications/${Uri.encodeComponent(id)}',
      body: <String, dynamic>{'status': status},
    );
  }

  Future<List<Map<String, dynamic>>> getApplicationDocuments(String applicationId) async {
    final payload = await _request(
      'GET',
      '/applications/${Uri.encodeComponent(applicationId)}/documents',
    );
    final data = payload['data'];
    if (data is! List) {
      throw const NimoApiException('कागदपत्रांची यादी मिळाली नाही.');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Uint8List> downloadApplicationDocument(
    String applicationId,
    String documentId,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    }

    final uri = _uri(
      '/applications/${Uri.encodeComponent(applicationId)}/documents/${Uri.encodeComponent(documentId)}',
    );
    late http.Response response;
    try {
      response = await _client.get(uri, headers: {
        'authorization': 'Bearer $token',
        'accept': 'application/octet-stream',
      });
    } catch (_) {
      throw const NimoApiException('कागदपत्र डाउनलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'कागदपत्र डाउनलोड करता आले नाही.';
      try {
        final payload = jsonDecode(response.body);
        final error = payload is Map ? payload['error'] : null;
        if (error is Map && error['message'] is String) {
          message = error['message'] as String;
        }
      } catch (_) {}
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    return response.bodyBytes;
  }

  void dispose() => _client.close();
}
).hasMatch(planId)) {
      throw const NimoApiException('अवैध Subscription Plan.');
    }
    final payload = await _request(
      'POST',
      '/subscriptions/free-activate',
      body: <String, dynamic>{'planId': planId},
    );
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('Subscription सक्रिय झाले नाही.');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> uploadAdminShortVideo(
    String recordId,
    Uint8List bytes,
    String fileName,
  ) async {
    if (bytes.length < 12 || bytes.length > 50 * 1024 * 1024) {
      throw const NimoApiException('व्हिडिओ 50 MB पेक्षा लहान MP4 असावा.');
    }
    if (String.fromCharCodes(bytes.sublist(4, 8)) != 'ftyp') {
      throw const NimoApiException('फक्त वैध MP4 व्हिडिओ अपलोड करा.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    late http.Response response;
    try {
      response = await _client.put(
        _uri('/admin/content/shortVideos/${Uri.encodeComponent(recordId)}/video'),
        headers: {
          'authorization': 'Bearer $token',
          'content-type': 'video/mp4',
          'content-length': bytes.length.toString(),
          'x-file-name': fileName,
          'accept': 'application/json',
        },
        body: bytes,
      );
    } catch (_) {
      throw const NimoApiException('व्हिडिओ अपलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      payload = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      throw const NimoApiException('सर्व्हरकडून चुकीचा प्रतिसाद मिळाला.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'];
      final message = error is Map && error['message'] is String ? error['message'] as String : 'व्हिडिओ अपलोड झाला नाही.';
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('अपलोडची माहिती मिळाली नाही.');
    return Map<String, dynamic>.from(data);
  }

  Uri customerShortVideoUri(String recordId) =>
      _uri('/content/shortVideos/${Uri.encodeComponent(recordId)}/video');

  Future<Map<String, String>> customerVideoHeaders() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    return {'authorization': 'Bearer $token'};
  }

  Future<Map<String, dynamic>> uploadAdminContentPdf(
    String collection,
    String recordId,
    Uint8List bytes,
    String fileName,
  ) async {
    if (!['governmentResolutions', 'offlineForms'].contains(collection)) {
      throw const NimoApiException('अवैध PDF प्रकार.');
    }
    if (bytes.length < 5 || bytes.length > 15 * 1024 * 1024) {
      throw const NimoApiException('PDF फाईल 15 MB पेक्षा लहान असावी.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    late http.Response response;
    try {
      response = await _client.put(
        _uri('/admin/content/$collection/${Uri.encodeComponent(recordId)}/pdf'),
        headers: {
          'authorization': 'Bearer $token',
          'content-type': 'application/pdf',
          'content-length': bytes.length.toString(),
          'x-file-name': fileName,
          'accept': 'application/json',
        },
        body: bytes,
      );
    } catch (_) {
      throw const NimoApiException('PDF अपलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      payload = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      throw const NimoApiException('सर्व्हरकडून चुकीचा प्रतिसाद मिळाला.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'];
      final message = error is Map && error['message'] is String ? error['message'] as String : 'PDF अपलोड झाली नाही.';
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('अपलोडची माहिती मिळाली नाही.');
    return Map<String, dynamic>.from(data);
  }

  Future<Uint8List> downloadCustomerContentPdf(String collection, String recordId) async {
    if (!['governmentResolutions', 'offlineForms'].contains(collection)) {
      throw const NimoApiException('अवैध PDF प्रकार.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    late http.Response response;
    try {
      response = await _client.get(
        _uri('/content/$collection/${Uri.encodeComponent(recordId)}/pdf'),
        headers: {'authorization': 'Bearer $token', 'accept': 'application/pdf'},
      );
    } catch (_) {
      throw const NimoApiException('PDF डाउनलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'PDF उपलब्ध नाही.';
      try {
        final decoded = jsonDecode(response.body);
        final error = decoded is Map ? decoded['error'] : null;
        if (error is Map && error['message'] is String) message = error['message'] as String;
      } catch (_) {}
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    if (response.bodyBytes.length < 5 || String.fromCharCodes(response.bodyBytes.take(5)) != '%PDF-') {
      throw const NimoApiException('सर्व्हरकडून वैध PDF मिळाली नाही.');
    }
    return response.bodyBytes;
  }

  Future<List<Map<String, dynamic>>> getCustomerCatalog(String kind) async {
    if (!['services', 'categories'].contains(kind)) {
      throw const NimoApiException('अवैध सेवा प्रकार.');
    }
    final payload = await _request('GET', '/catalog/$kind');
    final data = payload['data'];
    if (data is! List) throw const NimoApiException('सेवेची माहिती मिळाली नाही.');
    return data.whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> createCustomerApplication({
    required String serviceId,
    required List<Map<String, dynamic>> formData,
  }) async {
    final payload = await _request(
      'POST',
      '/applications',
      body: <String, dynamic>{
        'serviceId': serviceId,
        'formData': formData,
      },
    );
    final data = payload['data'];
    if (data is! Map) {
      throw const NimoApiException('अर्ज तयार झाल्याची माहिती मिळाली नाही.');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<List<Map<String, dynamic>>> getApplications() async {
    final payload = await _request('GET', '/applications');
    final data = payload['data'];
    if (data is! List) {
      throw const NimoApiException('अर्जांची माहिती मिळाली नाही.');
    }
    return data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<Map<String, dynamic>> getApplication(String id) async {
    final payload = await _request('GET', '/applications/${Uri.encodeComponent(id)}');
    final data = payload['data'];
    if (data is! Map) throw const NimoApiException('अर्ज सापडला नाही.');
    return Map<String, dynamic>.from(data);
  }

  Future<void> updateStatus(String id, String status) async {
    await _request(
      'PATCH',
      '/applications/${Uri.encodeComponent(id)}',
      body: <String, dynamic>{'status': status},
    );
  }

  Future<List<Map<String, dynamic>>> getApplicationDocuments(String applicationId) async {
    final payload = await _request(
      'GET',
      '/applications/${Uri.encodeComponent(applicationId)}/documents',
    );
    final data = payload['data'];
    if (data is! List) {
      throw const NimoApiException('कागदपत्रांची यादी मिळाली नाही.');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Uint8List> downloadApplicationDocument(
    String applicationId,
    String documentId,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const NimoApiException('कृपया पुन्हा लॉगिन करा.', statusCode: 401);
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const NimoApiException('लॉगिन टोकन उपलब्ध नाही.', statusCode: 401);
    }

    final uri = _uri(
      '/applications/${Uri.encodeComponent(applicationId)}/documents/${Uri.encodeComponent(documentId)}',
    );
    late http.Response response;
    try {
      response = await _client.get(uri, headers: {
        'authorization': 'Bearer $token',
        'accept': 'application/octet-stream',
      });
    } catch (_) {
      throw const NimoApiException('कागदपत्र डाउनलोड करताना सर्व्हरशी संपर्क झाला नाही.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'कागदपत्र डाउनलोड करता आले नाही.';
      try {
        final payload = jsonDecode(response.body);
        final error = payload is Map ? payload['error'] : null;
        if (error is Map && error['message'] is String) {
          message = error['message'] as String;
        }
      } catch (_) {}
      throw NimoApiException(message, statusCode: response.statusCode);
    }
    return response.bodyBytes;
  }

  void dispose() => _client.close();
}
