/// Configuration centralisée pour le positionnement des vêtements sur le mannequin
/// Permet un ajustement global instantané sans modifier le code UI
class LayoutConfig {
  // Positions verticales (en pourcentage de la hauteur du mannequin)
  static const double hatTopPadding = 0.07; // 7% du haut
  static const double torsoTopPadding = 0.18; // 18% du haut (hauts)
  static const double legsTopPadding = 0.48; // 48% du haut (bas)
  static const double shoesBottomPadding = 0.02; // 2% du bas (chaussures)

  // Largeurs (en pourcentage de la largeur du mannequin)
  static const double hatWidthFactor = 0.35; // 35% de la largeur
  static const double torsoWidthFactor = 0.60; // 60% de la largeur
  static const double legsWidthFactor = 0.45; // 45% de la largeur
  static const double shoesWidthFactor = 0.40; // 40% de la largeur

  // Hauteurs (en pourcentage de la hauteur du mannequin)
  static const double hatHeightFactor = 0.16; // 16% de la hauteur
  static const double torsoHeightFactor = 0.30; // 30% de la hauteur
  static const double legsHeightFactor = 0.42; // 42% de la hauteur
  static const double shoesHeightFactor = 0.10; // 10% de la hauteur

  // Décalages horizontaux (pour centrer)
  static const double hatLeftOffset = 70.0; // pixels fixes pour le chapeau
  static const double torsoLeftOffset = 0.30; // 30% de la largeur (centré)
  static const double legsLeftOffset = 0.225; // 22.5% de la largeur (centré)
  static const double shoesLeftOffset = 0.20; // 20% de la largeur (centré)

  // Facteur d'échelle global (pour la prévisualisation)
  static const double previewScaleFactor = 0.7;
}

