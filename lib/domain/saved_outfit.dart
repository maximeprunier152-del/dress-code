/// Modèle pour une tenue sauvegardée
class SavedOutfit {
  SavedOutfit({
    required this.id,
    required this.name,
    required this.category,
    required this.imagePath,
    required this.clothingIds,
    required this.date,
    this.notes,
  });

  final String id;
  final String name;
  final String category; // Quotidien, Soirée, Sport, Travail
  final String imagePath; // Chemin de l'image de la tenue
  final List<String> clothingIds; // IDs des vêtements utilisés
  final DateTime date;
  final String? notes; // Notes optionnelles (ex: "Bon pour les soirées d'été")

  /// Convertit la tenue en JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'imagePath': imagePath,
      'clothingIds': clothingIds,
      'date': date.toIso8601String(),
      'notes': notes,
    };
  }

  /// Crée une tenue depuis JSON
  factory SavedOutfit.fromJson(Map<String, dynamic> json) {
    return SavedOutfit(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      imagePath: json['imagePath'] as String,
      clothingIds: (json['clothingIds'] as List).map((e) => e as String).toList(),
      date: DateTime.parse(json['date'] as String),
      notes: json['notes'] as String?,
    );
  }

  /// Crée une copie avec des valeurs modifiées
  SavedOutfit copyWith({
    String? id,
    String? name,
    String? category,
    String? imagePath,
    List<String>? clothingIds,
    DateTime? date,
    String? notes,
  }) {
    return SavedOutfit(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      imagePath: imagePath ?? this.imagePath,
      clothingIds: clothingIds ?? this.clothingIds,
      date: date ?? this.date,
      notes: notes ?? this.notes,
    );
  }
}

