import 'package:flutter/material.dart';
import '../../services/user_preferences.dart';
import 'home_page.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final TextEditingController _pseudoController = TextEditingController();
  double _height = 175.0;
  double _weight = 70.0;
  bool _isMale = true; // Par défaut : homme

  @override
  void dispose() {
    _pseudoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 60),
              // Titre
              const Text(
                'Bienvenue dans Dress Code',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Crée ton profil pour commencer',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 60),
              // Champ Pseudo
              TextField(
                controller: _pseudoController,
                decoration: const InputDecoration(
                  labelText: 'Ton Pseudo',
                  hintText: 'Entre ton pseudo',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 32),
              // Sélecteur de Genre
              const Text(
                'Genre',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('Homme'),
                    icon: Icon(Icons.male),
                  ),
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('Femme'),
                    icon: Icon(Icons.female),
                  ),
                ],
                selected: {_isMale},
                onSelectionChanged: (Set<bool> newSelection) {
                  setState(() {
                    _isMale = newSelection.first;
                  });
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: Colors.deepPurple,
                  selectedForegroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const SizedBox(height: 32),
              // Slider Taille
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Ta Taille (cm)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${_height.toInt()} cm',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _height,
                      min: 140,
                      max: 220,
                      divisions: 80,
                      label: '${_height.toInt()} cm',
                      onChanged: (value) {
                        setState(() {
                          _height = value;
                        });
                      },
                      activeColor: Colors.deepPurple,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Slider Poids
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Ton Poids (kg)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${_weight.toInt()} kg',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _weight,
                      min: 40,
                      max: 150,
                      divisions: 110,
                      label: '${_weight.toInt()} kg',
                      onChanged: (value) {
                        setState(() {
                          _weight = value;
                        });
                      },
                      activeColor: Colors.deepPurple,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 60),
              // Bouton Entrer
              ElevatedButton(
                onPressed: () async {
                  if (_pseudoController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Veuillez entrer un pseudo'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }
                  
                  // Sauvegarder toutes les données utilisateur en parallèle (optimisé)
                  await UserPreferences.saveAllPreferences(
                    pseudo: _pseudoController.text.trim(),
                    height: _height,
                    weight: _weight,
                    isMale: _isMale,
                    registered: true,
                  );
                  
                  if (!context.mounted) return;
                  
                  // Navigation immédiate
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) => HomePage(
                        pseudo: _pseudoController.text.trim(),
                        height: _height,
                        weight: _weight,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Entrer dans mon Dressing',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

