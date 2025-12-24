/// Service pour récupérer les données météo (mock pour l'instant)
class WeatherService {
  /// Récupère les données météo actuelles (mock)
  /// TODO: Intégrer une vraie API météo (OpenWeatherMap, etc.)
  static Future<WeatherData> getCurrentWeather() async {
    // Simuler un délai réseau
    await Future.delayed(const Duration(milliseconds: 500));
    
    // Données mockées
    return WeatherData(
      location: 'Paris',
      temperature: 19,
      condition: '🌤️',
      description: 'Partiellement nuageux',
    );
  }
}

class WeatherData {
  final String location;
  final int temperature;
  final String condition;
  final String description;

  WeatherData({
    required this.location,
    required this.temperature,
    required this.condition,
    required this.description,
  });

  String get displayText {
    final coldWarning = temperature < 10 ? ' • Froid!' : '';
    return '$location • ${temperature}°C $condition$coldWarning';
  }
}

