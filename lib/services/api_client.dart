import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();
  static const String baseUrl = String.fromEnvironment(
    'VEL_API_BASE_URL',
    defaultValue: 'https://vel-backend-5l0o.onrender.com',
  );

  static const _accessTokenKey = 'apiAccessToken';
  static const _refreshTokenKey = 'apiRefreshToken';
  static const _userKey = 'apiUser';

  Future<bool> get hasSession async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(_accessTokenKey) ?? '').isNotEmpty &&
        (prefs.getString(_refreshTokenKey) ?? '').isNotEmpty;
  }

  Future<Map<String, dynamic>?> get currentUser async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
    String companyKey = 'vel',
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/auth/login'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'username': username.trim().toLowerCase(),
            'password': password,
            'companyKey': companyKey,
          }),
        )
        .timeout(const Duration(seconds: 25));
    final data = Map<String, dynamic>.from(_decode(response) as Map);
    await _saveSession(data);
    return Map<String, dynamic>.from(data['user'] as Map);
  }

  Future<Map<String, dynamic>> firebaseLogin({
    required String idToken,
    String companyKey = 'vel',
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/auth/firebase'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'idToken': idToken, 'companyKey': companyKey}),
        )
        .timeout(const Duration(seconds: 25));
    final data = Map<String, dynamic>.from(_decode(response) as Map);
    await _saveSession(data);
    return Map<String, dynamic>.from(data['user'] as Map);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userKey);
    await prefs.remove('currentUser');
    await prefs.remove('currentRole');
  }

  Future<Map<String, String>> authorizationHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey) ?? '';
    return {
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> getJson(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    return _authorizedRequest((headers) => http.get(uri, headers: headers));
  }

  Future<dynamic> postJson(
    String path,
    Map<String, dynamic> body, {
    String? idempotencyKey,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    return _authorizedRequest(
      (headers) => http.post(
        uri,
        headers: {...headers, 'Idempotency-Key': ?idempotencyKey},
        body: jsonEncode(body),
      ),
    );
  }

  Future<dynamic> _authorizedRequest(
    Future<http.Response> Function(Map<String, String> headers) request,
  ) async {
    var response = await request(
      await authorizationHeaders(),
    ).timeout(const Duration(seconds: 30));
    if (_sessionExpired(response)) {
      await _refresh();
      response = await request(
        await authorizationHeaders(),
      ).timeout(const Duration(seconds: 30));
    }
    return _decode(response);
  }

  bool _sessionExpired(http.Response response) {
    if (response.statusCode == 401) return true;
    if (response.statusCode != 403) return false;
    return response.body.toLowerCase().contains('expired session token');
  }

  Future<void> _refresh() async {
    final prefs = await SharedPreferences.getInstance();
    final refreshToken = prefs.getString(_refreshTokenKey) ?? '';
    if (refreshToken.isEmpty) throw ApiException('Your session has expired.');
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/auth/refresh'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'refreshToken': refreshToken}),
        )
        .timeout(const Duration(seconds: 25));
    final data = Map<String, dynamic>.from(_decode(response) as Map);
    await _saveSession(data);
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    final token = data['token']?.toString() ?? '';
    final refreshToken = data['refreshToken']?.toString() ?? '';
    final user = data['user'];
    if (token.isEmpty || refreshToken.isEmpty || user is! Map) {
      throw ApiException('The server returned an incomplete login response.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, token);
    await prefs.setString(_refreshTokenKey, refreshToken);
    await prefs.setString(_userKey, jsonEncode(user));
    await prefs.setString('currentUser', user['loginId']?.toString() ?? '');
    await prefs.setString('currentRole', user['role']?.toString() ?? '');
  }

  dynamic _decode(http.Response response) {
    dynamic decoded;
    try {
      decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
    } catch (_) {
      throw ApiException(
        'The server returned an unreadable response.',
        statusCode: response.statusCode,
      );
    }
    final data = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{'data': decoded};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        data['error']?.toString() ?? 'Request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }
}
