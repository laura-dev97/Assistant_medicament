import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class AuthService {
  AuthService({http.Client? client}) : _client = client ?? http.Client();

  static const String _sessionKey = 'com.assistant_medicament.server_session';
  final http.Client _client;

  Future<String?> sessionEnCours() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sessionKey);
  }

  void close() => _client.close();

  Future<void> creerCompte({
    required String nom,
    required String prenom,
    required String email,
    required String motDePasse,
  }) async {
    await _authentifier('register', {
      'nom': nom.trim(),
      'prenom': prenom.trim(),
      'email': email.trim().toLowerCase(),
      'mot_de_passe': motDePasse,
    });
  }

  Future<void> connecter({
    required String email,
    required String motDePasse,
  }) async {
    await _authentifier('login', {
      'email': email.trim().toLowerCase(),
      'mot_de_passe': motDePasse,
    });
  }

  Future<void> _authentifier(String action, Map<String, String> donnees) async {
    final response = await _client
        .post(
          Uri.parse(
            action == 'register'
                ? ApiConfig.registerEndpoint
                : ApiConfig.loginEndpoint,
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(donnees),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message =
          'Échec de l’authentification (HTTP ${response.statusCode}).';
      try {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body is Map<String, dynamic> && body['detail'] is String) {
          message = body['detail'] as String;
        }
      } on FormatException {
        // Keep the HTTP error when the server does not return JSON.
      }
      throw StateError(message);
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map<String, dynamic> || body['email'] is! String) {
      throw const FormatException('Réponse d’authentification invalide.');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, (body['email'] as String).toLowerCase());
  }

  Future<void> deconnecter() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
