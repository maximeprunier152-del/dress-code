import 'package:shared_preferences/shared_preferences.dart';

/// Service pour gérer l'état du tutoriel
class TutorialService {
  static const String _keyCurrentStep = 'tutorial_current_step';
  static const String _keyIsCompleted = 'tutorial_is_completed';
  static const String _keyIsPaused = 'tutorial_is_paused';

  /// Nombre total d'étapes du tutoriel
  static const int totalSteps = 7; // Ajout de l'étape Magic Dress

  /// Récupère l'étape actuelle du tutoriel (0 = non commencé, 1-6 = étapes)
  static Future<int> getCurrentStep() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyCurrentStep) ?? 0;
  }

  /// Définit l'étape actuelle du tutoriel
  static Future<void> setCurrentStep(int step) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyCurrentStep, step);
  }

  /// Vérifie si le tutoriel est complété
  static Future<bool> isCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsCompleted) ?? false;
  }

  /// Marque le tutoriel comme complété
  static Future<void> setCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsCompleted, completed);
    if (completed) {
      await prefs.setBool(_keyIsPaused, false);
    }
  }

  /// Vérifie si le tutoriel est en pause
  static Future<bool> isPaused() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsPaused) ?? false;
  }

  /// Met en pause ou reprend le tutoriel
  static Future<void> setPaused(bool paused) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsPaused, paused);
  }

  /// Passe à l'étape suivante
  static Future<void> nextStep() async {
    final current = await getCurrentStep();
    if (current < totalSteps) {
      await setCurrentStep(current + 1);
    } else {
      await setCompleted(true);
    }
  }

  /// Retourne à l'étape précédente
  static Future<void> previousStep() async {
    final current = await getCurrentStep();
    if (current > 0) {
      await setCurrentStep(current - 1);
    }
  }

  /// Calcule le pourcentage de progression
  static Future<double> getProgress() async {
    final current = await getCurrentStep();
    if (current == 0) return 0.0;
    return (current / totalSteps) * 100;
  }

  /// Réinitialise le tutoriel
  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCurrentStep);
    await prefs.remove(_keyIsCompleted);
    await prefs.remove(_keyIsPaused);
  }
}

