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
  
  // Controllers pour les règles horizontales
  late ScrollController _heightScrollController;
  late ScrollController _weightScrollController;
  
  // Valeurs sélectionnées (initialisées avec des valeurs par défaut)
  int _selectedHeight = 175; // Valeur par défaut : 175 cm
  int _selectedWeight = 70; // Valeur par défaut : 70 kg
  
  // Listes de valeurs pour les roulettes
  static const int _minHeight = 100;
  static const int _maxHeight = 220;
  static const int _minWeight = 35;
  static const int _maxWeight = 180;

  bool _isMale = true;
  bool _isLoading = false;
  bool _isCheckingPseudo = false;
  String? _pseudoError;

  static const double _itemWidth = 40.0; // Largeur de chaque graduation

  @override
  void initState() {
    super.initState();
    // Initialiser les controllers avec les valeurs par défaut
    // Pour les règles horizontales, on calcule la position initiale
    _heightScrollController = ScrollController(
      initialScrollOffset: (_selectedHeight - _minHeight) * _itemWidth,
    );
    _weightScrollController = ScrollController(
      initialScrollOffset: (_selectedWeight - _minWeight) * _itemWidth,
    );
    
    // Attendre que les widgets soient construits avant de scroller
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToValue(_heightScrollController, _selectedHeight, _minHeight);
      _scrollToValue(_weightScrollController, _selectedWeight, _minWeight);
    });
    
    // Écouter les changements de scroll pour mettre à jour les valeurs
    _heightScrollController.addListener(_onHeightScrollChanged);
    _weightScrollController.addListener(_onWeightScrollChanged);
  }
  
  void _scrollToValue(ScrollController controller, int value, int minValue) {
    if (controller.hasClients) {
      final targetOffset = (value - minValue) * _itemWidth;
      controller.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _pseudoController.dispose();
    _heightScrollController.removeListener(_onHeightScrollChanged);
    _heightScrollController.dispose();
    _weightScrollController.removeListener(_onWeightScrollChanged);
    _weightScrollController.dispose();
    super.dispose();
  }
  
  void _onHeightScrollChanged() {
    if (!_heightScrollController.hasClients) return;
    final offset = _heightScrollController.offset;
    final index = (offset / _itemWidth).round();
    final newHeight = _minHeight + index.clamp(0, _maxHeight - _minHeight);
    if (newHeight != _selectedHeight) {
      setState(() {
        _selectedHeight = newHeight;
      });
      // Retour haptique léger
      HapticFeedback.selectionClick();
      // Snap automatique vers la valeur la plus proche
      _snapToNearest(_heightScrollController, newHeight, _minHeight);
    }
  }
  
  void _onWeightScrollChanged() {
    if (!_weightScrollController.hasClients) return;
    final offset = _weightScrollController.offset;
    final index = (offset / _itemWidth).round();
    final newWeight = _minWeight + index.clamp(0, _maxWeight - _minWeight);
    if (newWeight != _selectedWeight) {
      setState(() {
        _selectedWeight = newWeight;
      });
      // Retour haptique léger
      HapticFeedback.selectionClick();
      // Snap automatique vers la valeur la plus proche
      _snapToNearest(_weightScrollController, newWeight, _minWeight);
    }
  }
  
  void _snapToNearest(ScrollController controller, int value, int minValue) {
    if (!controller.hasClients) return;
    // Attendre que le scroll soit terminé avant de snapper
    Future.delayed(const Duration(milliseconds: 200), () {
      if (controller.hasClients) {
        final targetOffset = (value - minValue) * _itemWidth;
        final currentOffset = controller.offset;
        // Snapper seulement si on n'est pas déjà à la bonne position
        if ((currentOffset - targetOffset).abs() > 1) {
          controller.animateTo(
            targetOffset,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      }
    });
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
      final height = _selectedHeight.toDouble();
      final weight = _selectedWeight.toDouble();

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
                _buildHorizontalRulePicker(
                  label: 'Taille',
                  unit: 'cm',
                  minValue: _minHeight,
                  maxValue: _maxHeight,
                  selectedValue: _selectedHeight,
                  controller: _heightScrollController,
                  icon: Icons.height,
                ),
                const SizedBox(height: 24),
                // Poids - Règle horizontale
                Text(
                  'Poids *',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 12),
                _buildHorizontalRulePicker(
                  label: 'Poids',
                  unit: 'kg',
                  minValue: _minWeight,
                  maxValue: _maxWeight,
                  selectedValue: _selectedWeight,
                  controller: _weightScrollController,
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

  Widget _buildHorizontalRulePicker({
    required String label,
    required String unit,
    required int minValue,
    required int maxValue,
    required int selectedValue,
    required ScrollController controller,
    required IconData icon,
  }) {
    final itemCount = maxValue - minValue + 1;
    final screenWidth = MediaQuery.of(context).size.width;
    final centerOffset = screenWidth / 2 - _itemWidth / 2;

    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6C63FF).withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Règle avec graduations
          ListView.builder(
            controller: controller,
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(), // Snap fluide sans animations lourdes
            padding: EdgeInsets.symmetric(horizontal: centerOffset),
            itemCount: itemCount,
            itemBuilder: (context, index) {
              final value = minValue + index;
              final isMajorTick = (value % 10 == 0);
              final isMediumTick = (value % 5 == 0 && value % 10 != 0);
              final isSelected = value == selectedValue;

              return Container(
                width: _itemWidth,
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Trait de graduation
                    Container(
                      width: isMajorTick ? 3 : (isMediumTick ? 2 : 1.5),
                      height: isMajorTick ? 50 : (isMediumTick ? 35 : 25),
                      color: isSelected
                          ? const Color(0xFF6C63FF)
                          : Colors.grey[300]!,
                    ),
                    const SizedBox(height: 4),
                    // Label pour les grandes graduations (tous les 10)
                    if (isMajorTick)
                      Text(
                        value.toString(),
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? const Color(0xFF6C63FF)
                              : Colors.grey[600]!,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          // Curseur fixe au centre (ligne violette)
          Positioned(
            left: centerOffset,
            top: 0,
            bottom: 0,
            child: Container(
              width: 2,
              color: const Color(0xFF6C63FF),
            ),
          ),
          // Affichage de la valeur sélectionnée au-dessus du curseur
          Positioned(
            left: centerOffset - 30,
            top: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF6C63FF),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    selectedValue.toString(),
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
          // Icône en haut à gauche
          Positioned(
            top: 12,
            left: 16,
            child: Icon(
              icon,
              color: const Color(0xFF6C63FF).withValues(alpha: 0.6),
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}

