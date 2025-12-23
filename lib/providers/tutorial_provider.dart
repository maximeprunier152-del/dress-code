import 'package:flutter/foundation.dart';
import '../services/tutorial_service.dart';

/// Provider pour gérer l'état du tutoriel
class TutorialProvider extends ChangeNotifier {
  int _currentStep = 0;
  bool _isCompleted = false;
  bool _isPaused = false;

  int get currentStep => _currentStep;
  bool get isCompleted => _isCompleted;
  bool get isPaused => _isPaused;
  bool get isActive => !_isCompleted && !_isPaused && _currentStep > 0 && _currentStep <= TutorialService.totalSteps;

  TutorialProvider() {
    _loadState();
  }

  Future<void> _loadState() async {
    _currentStep = await TutorialService.getCurrentStep();
    _isCompleted = await TutorialService.isCompleted();
    _isPaused = await TutorialService.isPaused();
    notifyListeners();
  }

  Future<void> startTutorial() async {
    await TutorialService.setCurrentStep(1);
    await TutorialService.setPaused(false);
    _currentStep = 1;
    _isPaused = false;
    _isCompleted = false;
    notifyListeners();
  }

  Future<void> nextStep() async {
    if (_currentStep < TutorialService.totalSteps) {
      await TutorialService.nextStep();
      _currentStep++;
      notifyListeners();
    } else {
      await completeTutorial();
    }
  }

  Future<void> previousStep() async {
    if (_currentStep > 1) {
      await TutorialService.previousStep();
      _currentStep--;
      notifyListeners();
    }
  }

  Future<void> pauseTutorial() async {
    await TutorialService.setPaused(true);
    _isPaused = true;
    notifyListeners();
  }

  Future<void> resumeTutorial() async {
    await TutorialService.setPaused(false);
    _isPaused = false;
    notifyListeners();
  }

  Future<void> skipTutorial() async {
    await TutorialService.setCompleted(true);
    _isCompleted = true;
    _isPaused = false;
    notifyListeners();
  }

  Future<void> completeTutorial() async {
    await TutorialService.setCompleted(true);
    _isCompleted = true;
    _isPaused = false;
    notifyListeners();
  }

  Future<double> getProgress() async {
    return await TutorialService.getProgress();
  }
}

