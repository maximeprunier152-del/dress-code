import 'package:cloud_firestore/cloud_firestore.dart';

/// Service pour gérer les données utilisateur dans Firestore
class UserService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Vérifie si un pseudo est déjà utilisé
  static Future<bool> isPseudoAvailable(String pseudo) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('pseudo', isEqualTo: pseudo)
          .limit(1)
          .get();
      return querySnapshot.docs.isEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Crée ou met à jour le profil utilisateur
  static Future<void> saveUserProfile({
    required String userId,
    required String pseudo,
    required bool isMale,
    required double height,
    required double weight,
  }) async {
    try {
      await _firestore.collection('users').doc(userId).set({
        'pseudo': pseudo,
        'isMale': isMale,
        'height': height,
        'weight': weight,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Erreur lors de la sauvegarde du profil: $e');
    }
  }

  /// Récupère le profil utilisateur
  static Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Vérifie si l'utilisateur a un profil complet
  static Future<bool> hasCompleteProfile(String userId) async {
    final profile = await getUserProfile(userId);
    return profile != null &&
        profile.containsKey('pseudo') &&
        profile.containsKey('height') &&
        profile.containsKey('weight') &&
        profile.containsKey('isMale');
  }
}

