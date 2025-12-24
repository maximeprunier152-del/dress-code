import 'package:shared_preferences/shared_preferences.dart';

class UserPreferences {
  // Cache pour éviter de récupérer SharedPreferences à chaque fois
  static SharedPreferences? _prefs;
  static Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }
  static const String _keyPseudo = 'user_pseudo';
  static const String _keyHeight = 'user_height';
  static const String _keyWeight = 'user_weight';
  static const String _keyRegistered = 'user_registered';
  static const String _keyGender = 'user_gender';

  // Pseudo
  static Future<String?> getPseudo() async {
    final prefs = await _instance;
    return prefs.getString(_keyPseudo);
  }

  static Future<void> setPseudo(String value) async {
    final prefs = await _instance;
    await prefs.setString(_keyPseudo, value);
  }

  // Taille (Height)
  static Future<double?> getHeight() async {
    final prefs = await _instance;
    return prefs.getDouble(_keyHeight);
  }

  static Future<void> setHeight(double value) async {
    final prefs = await _instance;
    await prefs.setDouble(_keyHeight, value);
  }

  // Poids (Weight)
  static Future<double?> getWeight() async {
    final prefs = await _instance;
    return prefs.getDouble(_keyWeight);
  }

  static Future<void> setWeight(double value) async {
    final prefs = await _instance;
    await prefs.setDouble(_keyWeight, value);
  }

  // Genre (Gender)
  static Future<bool> getGender() async {
    final prefs = await _instance;
    return prefs.getBool(_keyGender) ?? true; // Par défaut : true (homme)
  }

  static Future<void> setGender(bool isMale) async {
    final prefs = await _instance;
    await prefs.setBool(_keyGender, isMale);
  }

  // Statut d'enregistrement
  static Future<bool> isUserRegistered() async {
    final prefs = await _instance;
    return prefs.getBool(_keyRegistered) ?? false;
  }

  static Future<void> setRegistered(bool value) async {
    final prefs = await _instance;
    await prefs.setBool(_keyRegistered, value);
  }

  /// Sauvegarde toutes les préférences en une seule opération (optimisé)
  static Future<void> saveAllPreferences({
    required String pseudo,
    required double height,
    required double weight,
    required bool isMale,
    required bool registered,
  }) async {
    final prefs = await _instance;
    // Les opérations set* sont synchrones, on les exécute toutes en une fois
    prefs.setString(_keyPseudo, pseudo);
    prefs.setDouble(_keyHeight, height);
    prefs.setDouble(_keyWeight, weight);
    prefs.setBool(_keyGender, isMale);
    prefs.setBool(_keyRegistered, registered);
  }

  // Méthode pour réinitialiser toutes les préférences (optionnel, pour débug)
  static Future<void> clearAll() async {
    final prefs = await _instance;
    await prefs.remove(_keyPseudo);
    await prefs.remove(_keyHeight);
    await prefs.remove(_keyWeight);
    await prefs.remove(_keyRegistered);
    await prefs.remove(_keyGender);
    // Réinitialiser le cache après suppression
    _prefs = null;
  }
}

