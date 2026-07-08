import 'dart:convert';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class FirebaseAdminService {
  final Map<String, dynamic> _serviceAccount;

  FirebaseAdminService._(this._serviceAccount);

  static Future<FirebaseAdminService?> load() async {
    try {
      final b64 = dotenv.env['FIREBASE_SERVICE_ACCOUNT_B64'];
      if (b64 == null || b64.isEmpty) return null;
      final json = utf8.decode(base64.decode(b64));
      final data = jsonDecode(json) as Map<String, dynamic>;
      return FirebaseAdminService._(data);
    } catch (_) {
      return null;
    }
  }

  Future<String?> _getAccessToken() async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final payload = {
      'iss': _serviceAccount['client_email'],
      'scope': 'https://www.googleapis.com/auth/identitytoolkit '
          'https://www.googleapis.com/auth/firebase',
      'aud': _serviceAccount['token_uri'],
      'exp': now + 3600,
      'iat': now,
    };

    final privateKey = _serviceAccount['private_key'] as String;
    final jwt = JWT(payload);
    final token = jwt.sign(
      RSAPrivateKey(privateKey),
      algorithm: JWTAlgorithm.RS256,
    );

    final response = await http.post(
      Uri.parse(_serviceAccount['token_uri'] as String),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        'assertion': token,
      },
    );

    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['access_token'] as String?;
  }

  Future<String?> generateResetLink(String email) async {
    final accessToken = await _getAccessToken();
    if (accessToken == null) return null;

    final response = await http.post(
      Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'requestType': 'PASSWORD_RESET',
        'email': email,
        'returnOobLink': true,
      }),
    );

    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['oobLink'] as String?;
  }
}
