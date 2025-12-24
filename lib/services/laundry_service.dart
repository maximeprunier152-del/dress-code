import '../domain/clothing_item.dart';
import '../services/wardrobe_service.dart';

/// Service pour gérer le cycle de vie des vêtements (Laundry Mode)
class LaundryService {
  /// Durées de lavage prédéfinies
  static const Duration quickWash = Duration(hours: 2);
  static const Duration standardWash = Duration(hours: 24);
  static const Duration deepWash = Duration(hours: 48);

  /// Marque un vêtement comme sale et calcule la date de disponibilité
  static ClothingItem markAsDirty(ClothingItem item, Duration washDuration) {
    final availableAt = DateTime.now().add(washDuration);
    return item.copyWith(
      isDirty: true,
      availableAt: availableAt,
    );
  }

  /// Marque un vêtement comme propre (lavage terminé)
  static ClothingItem markAsClean(ClothingItem item) {
    return item.copyWith(
      isDirty: false,
      availableAt: null,
    );
  }

  /// Vérifie et met à jour automatiquement les vêtements dont le lavage est terminé
  static void checkAndUpdateAvailableItems() {
    final allItems = WardrobeService.getAllItems();
    
    for (var item in allItems) {
      if (item.isDirty && item.availableAt != null) {
        if (DateTime.now().isAfter(item.availableAt!)) {
          // Le lavage est terminé, marquer comme propre
          final cleanItem = markAsClean(item);
          WardrobeService.updateItem(cleanItem);
        }
      }
    }
  }

  /// Retourne tous les vêtements actuellement en lavage
  static List<ClothingItem> getDirtyItems() {
    return WardrobeService.getAllItems()
        .where((item) => item.isDirty && !item.isAvailable)
        .toList();
  }

  /// Retourne le temps restant avant qu'un vêtement soit disponible
  static Duration? getTimeUntilAvailable(ClothingItem item) {
    if (!item.isDirty || item.availableAt == null) return null;
    if (item.isAvailable) return Duration.zero;
    
    final now = DateTime.now();
    if (now.isAfter(item.availableAt!)) return Duration.zero;
    
    return item.availableAt!.difference(now);
  }

  /// Formate le temps restant en texte lisible
  static String formatTimeRemaining(Duration? duration) {
    if (duration == null || duration.isNegative || duration == Duration.zero) {
      return 'Disponible';
    }
    
    if (duration.inDays > 0) {
      return '${duration.inDays}j ${duration.inHours % 24}h';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}min';
    } else {
      return '${duration.inMinutes}min';
    }
  }
}

