import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/saved_outfit.dart';

class OutfitService {
  static const String _keySavedOutfits = 'saved_outfits';

  /// Sauvegarde une tenue
  static Future<void> saveOutfit(SavedOutfit outfit) async {
    final prefs = await SharedPreferences.getInstance();
    final outfits = await getSavedOutfits();
    
    // Vérifier si l'ID existe déjà (mise à jour) ou ajouter
    final index = outfits.indexWhere((o) => o.id == outfit.id);
    if (index != -1) {
      outfits[index] = outfit;
    } else {
      outfits.add(outfit);
    }
    
    // Encoder en JSON et sauvegarder
    final jsonList = outfits.map((o) => o.toJson()).toList();
    await prefs.setString(_keySavedOutfits, jsonEncode(jsonList));
  }

  /// Récupère toutes les tenues sauvegardées
  static Future<List<SavedOutfit>> getSavedOutfits() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_keySavedOutfits);
    
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }
    
    try {
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList.map((json) => SavedOutfit.fromJson(json as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  /// Supprime une tenue
  static Future<void> deleteOutfit(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final outfits = await getSavedOutfits();
    outfits.removeWhere((o) => o.id == id);
    
    final jsonList = outfits.map((o) => o.toJson()).toList();
    await prefs.setString(_keySavedOutfits, jsonEncode(jsonList));
  }

  /// Compte le nombre total de tenues
  static Future<int> getOutfitCount() async {
    final outfits = await getSavedOutfits();
    return outfits.length;
  }

  /// Met à jour une tenue (alias de saveOutfit qui gère déjà les mises à jour)
  static Future<void> updateOutfit(SavedOutfit outfit) async {
    await saveOutfit(outfit);
  }
}

