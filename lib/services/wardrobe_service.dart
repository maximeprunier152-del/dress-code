import '../domain/clothing_item.dart';

/// Service centralisé pour gérer toutes les listes de vêtements
class WardrobeService {
  // Tenue par défaut (ne doit PAS être dans les collections Firebase)
  static final ClothingItem defaultTshirt = ClothingItem(
    id: 'default_tshirt',
    name: 'T-shirt par défaut',
    category: 'Haut',
    subCategory: 'Couche 1',
    imagePath: 'assets/images/tshirt_base.png',
  );

  // Listes de vêtements par catégorie (mutables pour permettre l'ajout)
  static final List<ClothingItem> hatItems = [
    ClothingItem(
      id: 'hat-1',
      name: 'Casquette',
      category: 'Tête',
      imagePath: 'assets/images/casquette.png',
    ),
  ];

  static final List<ClothingItem> topItems = [
    ClothingItem(
      id: 'top-1',
      name: 'T-shirt',
      category: 'Haut',
      subCategory: 'Couche 1',
      imagePath: 'assets/images/tshirt.png',
    ),
    // Note: Le t-shirt tshirt_base.png est maintenant utilisé comme defaultTshirt
    // et ne doit pas apparaître dans la liste des vêtements de l'utilisateur
  ];

  static final List<ClothingItem> bottomItems = [
    ClothingItem(
      id: 'bottom-1',
      name: 'Jean',
      category: 'Bas',
      imagePath: 'assets/images/jean.png',
    ),
  ];

  static final List<ClothingItem> shoeItems = [
    ClothingItem(
      id: 'shoe-1',
      name: 'Baskets',
      category: 'Chaussures',
      imagePath: 'assets/images/baskets.png',
    ),
  ];

  /// Retourne tous les vêtements de toutes les catégories
  static List<ClothingItem> getAllItems() {
    return [
      ...hatItems,
      ...topItems,
      ...bottomItems,
      ...shoeItems,
    ];
  }

  /// Retourne les vêtements d'une catégorie spécifique
  static List<ClothingItem> getItemsByCategory(String category) {
    switch (category) {
      case 'Tête':
      case 'Accessoires':
        return hatItems;
      case 'Haut':
      case 'Hauts':
        return topItems;
      case 'Bas':
        return bottomItems;
      case 'Chaussures':
        return shoeItems;
      default:
        return [];
    }
  }

  /// Ajoute un vêtement à la catégorie appropriée
  static void addItem(ClothingItem item) {
    // Normaliser la catégorie pour compatibilité
    String normalizedCategory = item.category;
    if (item.category == 'Accessoires') {
      normalizedCategory = 'Tête'; // Stocker comme 'Tête' pour compatibilité
    } else if (item.category == 'Hauts') {
      normalizedCategory = 'Haut'; // Stocker comme 'Haut' pour compatibilité
    }
    
    // Créer un nouvel item avec la catégorie normalisée
    final normalizedItem = ClothingItem(
      id: item.id,
      name: item.name,
      category: normalizedCategory,
      subCategory: item.subCategory,
      imagePath: item.imagePath,
      scale: item.scale,
      rotation: item.rotation,
      dx: item.dx,
      dy: item.dy,
      tiltX: item.tiltX,
    );
    
    switch (normalizedCategory) {
      case 'Tête':
        hatItems.add(normalizedItem);
        break;
      case 'Haut':
        topItems.add(normalizedItem);
        break;
      case 'Bas':
        bottomItems.add(normalizedItem);
        break;
      case 'Chaussures':
        shoeItems.add(normalizedItem);
        break;
    }
  }

  /// Met à jour un vêtement dans la catégorie appropriée
  static void updateItem(ClothingItem updatedItem) {
    switch (updatedItem.category) {
      case 'Tête':
        final index = hatItems.indexWhere((item) => item.id == updatedItem.id);
        if (index != -1) {
          hatItems[index] = updatedItem;
        }
        break;
      case 'Haut':
        final index = topItems.indexWhere((item) => item.id == updatedItem.id);
        if (index != -1) {
          topItems[index] = updatedItem;
        }
        break;
      case 'Bas':
        final index = bottomItems.indexWhere((item) => item.id == updatedItem.id);
        if (index != -1) {
          bottomItems[index] = updatedItem;
        }
        break;
      case 'Chaussures':
        final index = shoeItems.indexWhere((item) => item.id == updatedItem.id);
        if (index != -1) {
          shoeItems[index] = updatedItem;
        }
        break;
    }
  }

  /// Retourne l'asset par défaut pour une catégorie
  static String getDefaultAssetForCategory(String category) {
    switch (category) {
      case 'Tête':
        return 'assets/images/casquette.png';
      case 'Haut':
        return 'assets/images/tshirt.png';
      case 'Bas':
        return 'assets/images/jean.png';
      case 'Chaussures':
        return 'assets/images/baskets.png';
      default:
        return 'assets/images/tshirt.png';
    }
  }

  /// Retourne un vêtement par son ID
  static ClothingItem? getItemById(String id) {
    final allItems = getAllItems();
    try {
      return allItems.firstWhere((item) => item.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Retourne une liste de vêtements par leurs IDs
  static List<ClothingItem> getItemsByIds(List<String> ids) {
    final allItems = getAllItems();
    final List<ClothingItem> result = [];
    for (final id in ids) {
      try {
        final item = allItems.firstWhere((item) => item.id == id);
        result.add(item);
      } catch (e) {
        // Item non trouvé, on l'ignore
      }
    }
    return result;
  }
}

