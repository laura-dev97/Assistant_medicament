import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/medicament.dart';

class LocalMedicamentStorage {
  static const String _cle = 'mes_medicaments_prefs';
  static const String _cleEnAttente = 'medicaments_en_attente';

  Future<void> sauvegarder(List<Medicament> liste) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cle, jsonEncode(liste.map(_versJson).toList()));
  }

  Future<List<Medicament>> charger() async {
    final prefs = await SharedPreferences.getInstance();
    final listeJson = prefs.getString(_cle);
    if (listeJson == null) return [];

    final decoded = jsonDecode(listeJson);
    if (decoded is! List) {
      throw const FormatException('Le catalogue local est invalide.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(Medicament.fromJson)
        .toList();
  }

  Future<void> ajouterEnAttente(Medicament medicament) async {
    final prefs = await SharedPreferences.getInstance();
    final enAttente = await chargerEnAttente();
    if (!enAttente.any((item) => item.id == medicament.id)) {
      enAttente.add(medicament);
      await prefs.setString(
        _cleEnAttente,
        jsonEncode(enAttente.map(_versJson).toList()),
      );
    }

    final catalogue = await charger();
    if (!catalogue.any((item) => item.id == medicament.id)) {
      await sauvegarder([...catalogue, medicament]);
    }
  }

  Future<List<Medicament>> chargerEnAttente() async {
    final prefs = await SharedPreferences.getInstance();
    final listeJson = prefs.getString(_cleEnAttente);
    if (listeJson == null) return [];

    final decoded = jsonDecode(listeJson);
    if (decoded is! List) {
      throw const FormatException('La file de synchronisation est invalide.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(Medicament.fromJson)
        .toList();
  }

  Future<void> retirerDeLaFile(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final enAttente = await chargerEnAttente();
    enAttente.removeWhere((medicament) => medicament.id == id);
    await prefs.setString(
      _cleEnAttente,
      jsonEncode(enAttente.map(_versJson).toList()),
    );
  }

  Future<void> effacer() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cle);
    await prefs.remove(_cleEnAttente);
  }

  Map<String, dynamic> _versJson(Medicament medicament) => {
    'id': medicament.id,
    'nom': medicament.nom,
    'molecule': medicament.molecule,
    'posologie': medicament.posologie,
    'effets_secondaires': medicament.effetsSecondaires,
    'contre_indications': medicament.contreIndications,
    'sans_ordonnance': medicament.sansOrdonnance,
    'valide': medicament.valide,
  };
}
