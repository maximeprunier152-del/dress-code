class ClothingItem {
  ClothingItem({
    required this.id,
    required this.name,
    required this.category,
    this.subCategory,
    required this.imagePath,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.dx = 0.0,
    this.dy = 0.0,
    this.tiltX = 0.0,
    this.isDirty = false,
    this.availableAt,
  });

  final String id;
  final String name;
  final String category; // ex: Haut, Bas, Chaussures, Tête
  final String? subCategory; // ex: Couche 1 / 2 / 3 pour les hauts
  final String imagePath; // chemin local ou asset
  
  // Propriétés de transformation visuelle
  final double scale; // Zoom (défaut: 1.0)
  final double rotation; // Rotation en radians (défaut: 0.0)
  final double dx; // Décalage horizontal (défaut: 0.0)
  final double dy; // Décalage vertical (défaut: 0.0)
  final double tiltX; // Inclinaison 3D - Perspective verticale (défaut: 0.0)
  
  // Propriétés de cycle de vie (Laundry Mode)
  final bool isDirty; // Indique si le vêtement est en lavage
  final DateTime? availableAt; // Date/heure à laquelle le vêtement sera disponible (null si pas en lavage)

  ClothingItem copyWith({
    String? id,
    String? name,
    String? category,
    String? subCategory,
    String? imagePath,
    double? scale,
    double? rotation,
    double? dx,
    double? dy,
    double? tiltX,
    bool? isDirty,
    DateTime? availableAt,
  }) {
    return ClothingItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      subCategory: subCategory ?? this.subCategory,
      imagePath: imagePath ?? this.imagePath,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      dx: dx ?? this.dx,
      dy: dy ?? this.dy,
      tiltX: tiltX ?? this.tiltX,
      isDirty: isDirty ?? this.isDirty,
      availableAt: availableAt ?? this.availableAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'subCategory': subCategory,
      'imagePath': imagePath,
      'scale': scale,
      'rotation': rotation,
      'dx': dx,
      'dy': dy,
      'tiltX': tiltX,
      'isDirty': isDirty,
      'availableAt': availableAt?.toIso8601String(),
    };
  }

  factory ClothingItem.fromJson(Map<String, dynamic> json) {
    return ClothingItem(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      subCategory: json['subCategory'] as String?,
      imagePath: json['imagePath'] as String,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      dx: (json['dx'] as num?)?.toDouble() ?? 0.0,
      dy: (json['dy'] as num?)?.toDouble() ?? 0.0,
      tiltX: (json['tiltX'] as num?)?.toDouble() ?? 0.0,
      isDirty: json['isDirty'] as bool? ?? false,
      availableAt: json['availableAt'] != null 
          ? DateTime.parse(json['availableAt'] as String)
          : null,
    );
  }
  
  /// Vérifie si le vêtement est disponible (pas sale ou lavage terminé)
  bool get isAvailable {
    if (!isDirty) return true;
    if (availableAt == null) return true;
    return DateTime.now().isAfter(availableAt!);
  }
}

