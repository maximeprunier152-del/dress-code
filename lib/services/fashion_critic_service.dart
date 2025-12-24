import 'dart:math';

/// Service pour le critique de mode IA (mock)
class FashionCriticService {
  static final Random _random = Random();

  static final List<String> _niceFeedback = [
    'Choix de couleurs audacieux !',
    'Classique et intemporel.',
    'Style moderne et élégant.',
    'Tenue parfaite pour l\'occasion !',
    'Les couleurs se marient à merveille.',
    'Look sophistiqué et raffiné.',
    'Excellent sens du style !',
    'Tenue qui vous met en valeur.',
  ];

  static final List<String> _sarcasticFeedback = [
    'Hmm, intéressant...',
    'C\'est... un choix.',
    'Vous avez vraiment osé !',
    'Original, c\'est le moins qu\'on puisse dire.',
    'Ça ne manque pas de personnalité.',
    'Vous avez votre propre style, c\'est sûr.',
    'C\'est audacieux, je vous l\'accorde.',
    'Pas mal... pour un premier essai.',
  ];

  /// Génère une critique de mode
  static FashionCritique critiqueOutfit({bool isNice = true}) {
    final score = 75 + _random.nextInt(26); // Score entre 75 et 100
    final feedbackList = isNice ? _niceFeedback : _sarcasticFeedback;
    final feedback = feedbackList[_random.nextInt(feedbackList.length)];

    return FashionCritique(
      score: score,
      feedback: feedback,
      isNice: isNice,
    );
  }
}

class FashionCritique {
  final int score;
  final String feedback;
  final bool isNice;

  FashionCritique({
    required this.score,
    required this.feedback,
    required this.isNice,
  });
}

