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
  
  // Valeurs sélectionnées avec ValueNotifier pour éviter les rebuilds complets
  final ValueNotifier<double> _heightNotifier = ValueNotifier<double>(175.0);
  final ValueNotifier<double> _weightNotifier = ValueNotifier<double>(70.0);
  
  // Getters pour accéder aux valeurs
  double get _selectedHeight => _heightNotifier.value;
  double get _selectedWeight => _weightNotifier.value;
  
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
    _heightNotifier.dispose();
    _weightNotifier.dispose();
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

      // Vérifier le pseudo seulement si pas déjà vérifié (éviter double vérification)
      if (_pseudoError == null) {
        final isAvailable = await UserService.isPseudoAvailable(pseudo);
        if (!isAvailable) {
          setState(() {
            _pseudoError = 'Ce pseudo est déjà utilisé';
            _isLoading = false;
          });
          return;
        }
      }

      // Paralléliser les sauvegardes Firestore et SharedPreferences pour gagner du temps
      await Future.wait([
        // Sauvegarder dans Firestore (avec gestion d'erreur silencieuse si timeout)
        UserService.saveUserProfile(
          userId: user.uid,
          pseudo: pseudo,
          isMale: _isMale,
          height: height,
          weight: weight,
        ).catchError((e) {
          // Si Firestore échoue, on continue quand même avec SharedPreferences
          // Le profil sera synchronisé plus tard
        }),
        // Sauvegarder dans SharedPreferences (toujours en parallèle)
        UserPreferences.saveAllPreferences(
          pseudo: pseudo,
          height: height,
          weight: weight,
          isMale: _isMale,
          registered: true,
        ),
      ]);

      if (mounted) {
        // Navigation immédiate sans attendre le chargement complet de HomePage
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
      // Même en cas d'erreur, sauvegarder localement pour ne pas perdre les données
      try {
        final pseudo = _pseudoController.text.trim();
        await UserPreferences.saveAllPreferences(
          pseudo: pseudo,
          height: _selectedHeight,
          weight: _selectedWeight,
          isMale: _isMale,
          registered: true,
        );
        
        if (mounted) {
          // Navigation même en cas d'erreur Firestore
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => HomePage(
                pseudo: pseudo,
                height: _selectedHeight,
                weight: _selectedWeight,
              ),
            ),
            (route) => false,
          );
        }
      } catch (localError) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => _isLoading = false);
        }
      }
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
                ValueListenableBuilder<double>(
                  valueListenable: _heightNotifier,
                  builder: (context, heightValue, _) {
                    return _buildModernSlider(
                      label: 'Taille',
                      unit: 'cm',
                      minValue: _minHeight,
                      maxValue: _maxHeight,
                      value: heightValue,
                      onChanged: (value) {
                        _heightNotifier.value = value;
                        HapticFeedback.selectionClick();
                      },
                      icon: Icons.height,
                    );
                  },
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
                ValueListenableBuilder<double>(
                  valueListenable: _weightNotifier,
                  builder: (context, weightValue, _) {
                    return _buildModernSlider(
                      label: 'Poids',
                      unit: 'kg',
                      minValue: _minWeight,
                      maxValue: _maxWeight,
                      value: weightValue,
                      onChanged: (value) {
                        _weightNotifier.value = value;
                        HapticFeedback.selectionClick();
                      },
                      icon: Icons.monitor_weight,
                    );
                  },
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
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6C63FF).withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icône et label
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 16),
            child: Row(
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
          ),
          // Slider segmenté avec curseur intégré
          LayoutBuilder(
            builder: (context, constraints) {
              final trackWidth = constraints.maxWidth - 32; // Padding latéral
              final trackHeight = 56.0; // Hauteur de la barre
              final thumbWidth = 80.0; // Largeur du curseur
              final thumbHeight = 48.0; // Hauteur du curseur
              
              // Position du curseur (centré sur la valeur)
              final thumbPosition = fillPercentage * trackWidth;
              final thumbLeft = (thumbPosition - thumbWidth / 2).clamp(0.0, trackWidth - thumbWidth);
              
              // Taille de l'icône à droite (s'agrandit avec la valeur)
              final iconSize = 20.0 + (fillPercentage * 12.0); // De 20 à 32
              
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Barre de fond (violet très clair)
                    Container(
                      width: trackWidth,
                      height: trackHeight,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    // Remplissage violet foncé jusqu'au centre du curseur
                    Positioned(
                      left: 0,
                      top: 0,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          width: thumbLeft + thumbWidth / 2,
                          height: trackHeight,
                          decoration: const BoxDecoration(
                            color: Color(0xFF6C63FF),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(30),
                              bottomLeft: Radius.circular(30),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Curseur encastré (rectangle arrondi blanc)
                    Positioned(
                      left: thumbLeft,
                      top: (trackHeight - thumbHeight) / 2,
                      child: Container(
                        width: thumbWidth,
                        height: thumbHeight,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                value.round().toString(),
                                style: GoogleFonts.poppins(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF6C63FF),
                                  height: 1.0,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                unit,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF6C63FF).withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Zone cliquable pour le slider avec GlobalKey pour calculer la position
                    _SliderInteractiveArea(
                      trackWidth: trackWidth,
                      trackHeight: trackHeight,
                      minValue: minValue,
                      maxValue: maxValue,
                      onValueChanged: (newValue) {
                        onChanged(newValue);
                        HapticFeedback.selectionClick();
                      },
                    ),
                    // Icône à droite qui s'agrandit
                    Positioned(
                      right: 16,
                      top: (trackHeight - iconSize) / 2,
                      child: Icon(
                        icon,
                        size: iconSize,
                        color: const Color(0xFF6C63FF).withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// Widget pour gérer l'interaction tactile du slider
class _SliderInteractiveArea extends StatefulWidget {
  final double trackWidth;
  final double trackHeight;
  final double minValue;
  final double maxValue;
  final ValueChanged<double> onValueChanged;

  const _SliderInteractiveArea({
    required this.trackWidth,
    required this.trackHeight,
    required this.minValue,
    required this.maxValue,
    required this.onValueChanged,
  });

  @override
  State<_SliderInteractiveArea> createState() => _SliderInteractiveAreaState();
}

class _SliderInteractiveAreaState extends State<_SliderInteractiveArea> {
  final GlobalKey _key = GlobalKey();

  void _updateValue(Offset localPosition) {
    final newPosition = localPosition.dx.clamp(0.0, widget.trackWidth);
    final newPercentage = newPosition / widget.trackWidth;
    final newValue = widget.minValue + (newPercentage * (widget.maxValue - widget.minValue));
    widget.onValueChanged(newValue.clamp(widget.minValue, widget.maxValue));
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: GestureDetector(
        key: _key,
        onHorizontalDragUpdate: (details) {
          final RenderBox? box = _key.currentContext?.findRenderObject() as RenderBox?;
          if (box != null) {
            final localPosition = box.globalToLocal(details.globalPosition);
            _updateValue(localPosition);
          }
        },
        onTapDown: (details) {
          final RenderBox? box = _key.currentContext?.findRenderObject() as RenderBox?;
          if (box != null) {
            final localPosition = box.globalToLocal(details.globalPosition);
            _updateValue(localPosition);
          }
        },
        child: Container(
          color: Colors.transparent,
        ),
      ),
    );
  }
}

