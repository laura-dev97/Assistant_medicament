import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalAuthService {
  static const String _accountsKey = 'com.assistant_medicament.local_accounts';
  static const String _sessionKey = 'com.assistant_medicament.current_session';

  Future<String?> sessionEnCours() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sessionKey);
  }

  Future<void> creerCompte({
    required String nom,
    required String prenom,
    required String email,
    required String motDePasse,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final comptes = _lireComptes(prefs.getString(_accountsKey));
    final emailNormalise = email.trim().toLowerCase();

    if (comptes.containsKey(emailNormalise)) {
      throw StateError(
        'Un compte avec cette adresse existe déjà sur cet appareil.',
      );
    }

    final aleatoire = Random.secure();
    final sel = List<int>.generate(
      16,
      (_) => aleatoire.nextInt(256),
    ).map((octet) => octet.toRadixString(16).padLeft(2, '0')).join();
    comptes[emailNormalise] = {
      'salt': sel,
      'passwordHash': _hachage(sel, motDePasse),
      'nom': nom.trim(),
      'prenom': prenom.trim(),
    };

    await prefs.setString(_accountsKey, jsonEncode(comptes));
    await prefs.setString(_sessionKey, emailNormalise);
  }

  Future<void> connecter({
    required String email,
    required String motDePasse,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final comptes = _lireComptes(prefs.getString(_accountsKey));
    final emailNormalise = email.trim().toLowerCase();
    final compte = comptes[emailNormalise];

    if (compte == null ||
        compte['passwordHash'] != _hachage(compte['salt']!, motDePasse)) {
      throw StateError('Adresse e-mail ou mot de passe incorrect.');
    }

    await prefs.setString(_sessionKey, emailNormalise);
  }

  Future<void> deconnecter() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Map<String, Map<String, String>> _lireComptes(String? donnees) {
    if (donnees == null) return {};
    final decoded = jsonDecode(donnees);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Les comptes locaux sont invalides.');
    }

    return decoded.map((email, valeur) {
      if (valeur is! Map<String, dynamic> ||
          valeur['salt'] is! String ||
          valeur['passwordHash'] is! String ||
          (valeur['nom'] != null && valeur['nom'] is! String) ||
          (valeur['prenom'] != null && valeur['prenom'] is! String)) {
        throw const FormatException('Un compte local est invalide.');
      }
      return MapEntry(email, {
        'salt': valeur['salt'] as String,
        'passwordHash': valeur['passwordHash'] as String,
        'nom': valeur['nom'] as String? ?? '',
        'prenom': valeur['prenom'] as String? ?? '',
      });
    });
  }

  String _hachage(String sel, String motDePasse) =>
      sha256.convert(utf8.encode('$sel:$motDePasse')).toString();
}
