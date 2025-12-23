import '../domain/clothing_item.dart';

/// Modèle de données pour un post de tenue dans le Hub.
/// IMPORTANT : Ne contient AUCUNE donnée personnelle sensible.
/// Les données autorisées sont : image, pseudo, liste_vetements, date, likes.
/// Les données INTERDITES (poids, taille, nom_reel, adresse, email) ne doivent JAMAIS être incluses.
class OutfitPost {
  OutfitPost({
    required this.id,
    required this.imagePath,
    required this.pseudo,
    required this.clothingItems, // Liste des vêtements (références)
    required this.date,
    this.likes = 0,
  });

  final String id; // Identifiant unique du post
  final String imagePath; // Chemin vers l'image de la tenue
  final String pseudo; // Pseudo de l'auteur (UNIQUEMENT le pseudo, pas le nom réel)
  final List<ClothingItem> clothingItems; // Liste des vêtements portés
  final DateTime date; // Date de publication
  final int likes; // Nombre de likes

  /// Convertit le post en JSON (pour stockage/firebase)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'imagePath': imagePath,
      'pseudo': pseudo,
      'clothingItems': clothingItems.map((item) => item.toJson()).toList(),
      'date': date.toIso8601String(),
      'likes': likes,
    };
  }

  /// Crée un post depuis JSON
  factory OutfitPost.fromJson(Map<String, dynamic> json) {
    return OutfitPost(
      id: json['id'] as String,
      imagePath: json['imagePath'] as String,
      pseudo: json['pseudo'] as String,
      clothingItems: (json['clothingItems'] as List)
          .map((item) => ClothingItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      date: DateTime.parse(json['date'] as String),
      likes: (json['likes'] as num?)?.toInt() ?? 0,
    );
  }

  /// Crée une copie avec des valeurs modifiées
  OutfitPost copyWith({
    String? id,
    String? imagePath,
    String? pseudo,
    List<ClothingItem>? clothingItems,
    DateTime? date,
    int? likes,
  }) {
    return OutfitPost(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      pseudo: pseudo ?? this.pseudo,
      clothingItems: clothingItems ?? this.clothingItems,
      date: date ?? this.date,
      likes: likes ?? this.likes,
    );
  }
}

