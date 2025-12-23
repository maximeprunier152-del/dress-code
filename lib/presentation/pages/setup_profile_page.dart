import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/user_service.dart';
import '../../services/user_preferences.dart';
import 'home_page.dart';

class SetupProfilePage extends StatefulWidget {
  const SetupProfilePage({super.key});

  @override
  State<SetupProfilePage> createState() => _SetupProfilePageState();
}

class _SetupProfilePageState extends State<SetupProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _pseudoController = TextEditingController();
  
  // Valeurs sélectionnées (initialisées avec des valeurs par défaut)
  double _selectedHeight = 175.0; // Valeur par défaut : 175 cm
  double _selectedWeight = 70.0; // Valeur par défaut : 70 kg
  
  // Plages de valeurs
  static const double _minHeight = 100.0;
  static const double _maxHeight = 220.0;
  static const double _minWeight = 35.0;
  static const double _maxWeight = 180.0;

  bool _isMale = true;
  bool _isLoading = false;
  bool _isCheckingPseudo = false;
  String? _pseudoError;

  @override
  void dispose() {
    _pseudoController.dispose();
    super.dispose();
  }

  Future<void> _checkPseudoAvailability() async {
    final pseudo = _pseudoController.text.trim();
    if (pseudo.isEmpty) {
      setState(() {
        _pseudoError = null;
      });
      return;
    }

    setState(() {
      _isCheckingPseudo = true;
      _pseudoError = null;
    });

    final isAvailable = await UserService.isPseudoAvailable(pseudo);
    setState(() {
      _isCheckingPseudo = false;
      if (!isAvailable) {
        _pseudoError = 'Ce pseudo est déjà utilisé';
      }
    });
  }

  Future<void> _submitProfile() async {
    // Validation du pseudo (les roulettes garantissent toujours des valeurs valides)
    if (!_formKey.currentState!.validate()) return;
    if (_pseudoError != null) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Aucun utilisateur connecté');
      }

      final pseudo = _pseudoController.text.trim();
      final height = _selectedHeight;
      final weight = _selectedWeight;

      // Vérifier une dernière fois que le pseudo est disponible
      final isAvailable = await UserService.isPseudoAvailable(pseudo);
      if (!isAvailable) {
        setState(() {
          _pseudoError = 'Ce pseudo est déjà utilisé';
          _isLoading = false;
        });
        return;
      }

      // Sauvegarder dans Firestore
      await UserService.saveUserProfile(
        userId: user.uid,
        pseudo: pseudo,
        isMale: _isMale,
        height: height,
        weight: weight,
      );

      // Sauvegarder aussi dans SharedPreferences pour compatibilité
      await UserPreferences.setPseudo(pseudo);
      await UserPreferences.setHeight(height);
      await UserPreferences.setWeight(weight);
      await UserPreferences.setGender(_isMale);
      await UserPreferences.setRegistered(true);

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => HomePage(
              pseudo: pseudo,
              height: height,
              weight: weight,
            ),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: Text(
          'Créer mon profil',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                Text(
                  'Complétez votre profil',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ces informations permettront de personnaliser votre expérience',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 32),
                // Pseudo
                TextFormField(
                  controller: _pseudoController,
                  decoration: InputDecoration(
                    labelText: 'Pseudo *',
                    hintText: 'Votre pseudo unique',
                    prefixIcon: const Icon(Icons.person),
                    suffixIcon: _isCheckingPseudo
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    labelStyle: GoogleFonts.poppins(),
                    errorText: _pseudoError,
                  ),
                  style: GoogleFonts.poppins(),
                  onChanged: (value) {
                    if (_pseudoError != null) {
                      setState(() {
                        _pseudoError = null;
                      });
                    }
                  },
                  onEditingComplete: _checkPseudoAvailability,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Le pseudo est obligatoire';
                    }
                    if (value.trim().length < 3) {
                      return 'Le pseudo doit contenir au moins 3 caractères';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                // Genre
                Text(
                  'Genre *',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildGenderOption(
                        label: 'Homme',
                        icon: Icons.male,
                        isSelected: _isMale,
                        onTap: () => setState(() => _isMale = true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildGenderOption(
                        label: 'Femme',
                        icon: Icons.female,
                        isSelected: !_isMale,
                        onTap: () => setState(() => _isMale = false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Taille - Roulette
                Text(
                  'Taille *',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 12),
                _buildModernSlider(
                  label: 'Taille',
                  unit: 'cm',
                  minValue: _minHeight,
                  maxValue: _maxHeight,
                  value: _selectedHeight,
                  onChanged: (value) {
                    setState(() {
                      _selectedHeight = value;
                    });
                    HapticFeedback.selectionClick();
                  },
                  icon: Icons.height,
                ),
                const SizedBox(height: 24),
                // Poids - Slider moderne
                Text(
                  'Poids *',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 12),
                _buildModernSlider(
                  label: 'Poids',
                  unit: 'kg',
                  minValue: _minWeight,
                  maxValue: _maxWeight,
                  value: _selectedWeight,
                  onChanged: (value) {
                    setState(() {
                      _selectedWeight = value;
                    });
                    HapticFeedback.selectionClick();
                  },
                  icon: Icons.monitor_weight,
                ),
                const SizedBox(height: 40),
                // Bouton de validation
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            'Créer mon profil',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGenderOption({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6C63FF) : Colors.white,
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6C63FF)
                : Colors.grey[300]!,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey[600],
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernSlider({
    required String label,
    required String unit,
    required double minValue,
    required double maxValue,
    required double value,
    required ValueChanged<double> onChanged,
    required IconData icon,
  }) {
    // Calculer le pourcentage de remplissage (0.0 à 1.0)
    final fillPercentage = (value - minValue) / (maxValue - minValue);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6C63FF).withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icône et label
          Row(
            children: [
              Icon(
                icon,
                color: const Color(0xFF6C63FF).withValues(alpha: 0.7),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Slider avec remplissage et bulle qui suit le curseur
          LayoutBuilder(
            builder: (context, constraints) {
              final sliderWidth = constraints.maxWidth;
              // Position de la bulle : centrée sur le curseur
              final thumbPosition = fillPercentage * sliderWidth;
              final bubbleOffset = thumbPosition - 40; // 40 = largeur approximative de la bulle / 2
              
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Fond gris clair
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  // Remplissage violet
                  FractionallySizedBox(
                    widthFactor: fillPercentage,
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  // Bulle avec valeur au-dessus du curseur
                  Positioned(
                    left: bubbleOffset.clamp(0.0, sliderWidth - 80),
                    top: -50,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            value.round().toString(),
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            unit,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Slider personnalisé
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 8,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 12,
                      ),
                      thumbColor: Colors.white,
                      activeTrackColor: Colors.transparent,
                      inactiveTrackColor: Colors.transparent,
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 20,
                      ),
                      overlayColor: const Color(0xFF6C63FF).withValues(alpha: 0.1),
                    ),
                    child: Slider(
                      value: value,
                      min: minValue,
                      max: maxValue,
                      onChanged: onChanged,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

