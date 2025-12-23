import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/clothing_item.dart';
import '../../domain/outfit_post.dart';
import '../../domain/saved_outfit.dart';
import '../../services/remove_bg_service.dart';
import '../../services/user_preferences.dart';
import '../../services/outfit_service.dart';
import '../../services/wardrobe_service.dart';
import '../../services/tutorial_service.dart';
import '../../widgets/clothing_editor.dart';
import 'login_page.dart';
import 'profile_page.dart';
import 'hub_page.dart';

class HomePage extends StatefulWidget {
  final String? pseudo;
  final double? height;
  final double? weight;

  const HomePage({
    super.key,
    this.pseudo,
    this.height,
    this.weight,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  int _selectedIndex = 1; // Index par défaut : Dressing (index 1)
  final ImagePicker _picker = ImagePicker();
  bool? _isMale; // Nullable pour gérer le temps de chargement
  final GlobalKey _outfitConfiguratorKey = GlobalKey(); // Pour capturer la tenue

  // Animations pour le tutoriel étape 4 (swipe horizontal)
  late AnimationController _shakeController;
  late AnimationController _pulseController;
  late Animation<double> _shakeAnimation;
  late Animation<double> _pulseAnimation;

  // État du tutoriel
  int _tutorialStep = 0;
  bool _hasSwipedInTutorialStep4 = false;
  bool _showSuccessMessage = false;
  // ignore: prefer_final_fields
  bool _isInitialLoad = true; // Pour désactiver les animations pendant le chargement

  @override
  void initState() {
    super.initState();
    // Initialiser avec les paramètres du widget si disponibles
    if (widget.height != null) userHeight = widget.height!;
    if (widget.weight != null) userWeight = widget.weight!;
    if (widget.pseudo != null) userPseudo = widget.pseudo;
    
    // Initialiser les controllers d'animation (sans démarrer immédiatement)
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    // Ne pas démarrer les animations immédiatement - attendre la fin du chargement

    // Animation de shake (oscillation de -15 à +15 pixels)
    _shakeAnimation = Tween<double>(begin: -15.0, end: 15.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.easeInOut),
    );

    // Animation de pulse (opacité de 0.3 à 1.0)
    _pulseAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Charger l'état du tutoriel
    _loadTutorialState();
    
    // Charger depuis UserPreferences si les paramètres du widget ne sont pas fournis
    _loadUserData();
  }
  
  // Variables pour la morphologie (initialisées depuis WelcomePage, UserPreferences ou valeurs par défaut)
  double userHeight = 175.0; // Valeur par défaut
  double userWeight = 70.0; // Valeur par défaut
  String? userPseudo;
  
  Future<void> _loadUserData() async {
    // Si les paramètres du widget ne sont pas fournis, charger depuis UserPreferences
    if (widget.pseudo == null) {
      final savedPseudo = await UserPreferences.getPseudo();
      if (savedPseudo != null) {
        setState(() {
          userPseudo = savedPseudo;
        });
      }
    }
    
    if (widget.height == null) {
      final savedHeight = await UserPreferences.getHeight();
      if (savedHeight != null) {
        setState(() {
          userHeight = savedHeight;
        });
      }
    }
    
    if (widget.weight == null) {
      final savedWeight = await UserPreferences.getWeight();
      if (savedWeight != null) {
        setState(() {
          userWeight = savedWeight;
        });
      }
    }
    
    // Charger le genre depuis les préférences
    final savedGender = await UserPreferences.getGender();
    setState(() {
      _isMale = savedGender;
      _isInitialLoad = false; // Chargement terminé, activer les animations si nécessaire
    });
  }

  // Utiliser WardrobeService pour accéder aux listes
  List<ClothingItem> get hatItems => WardrobeService.hatItems;
  List<ClothingItem> get topItems => WardrobeService.topItems;
  List<ClothingItem> get bottomItems => WardrobeService.bottomItems;
  List<ClothingItem> get shoeItems => WardrobeService.shoeItems;

  int selectedHatIndex = 0; // 0 = vide, 1+ = index dans la liste
  int selectedTopIndex = 0;
  int selectedBottomIndex = 0;
  int selectedShoeIndex = 0;

  // PageControllers pour les PageView
  final PageController _hatPageController = PageController(initialPage: 0);
  final PageController _topPageController = PageController(initialPage: 0);
  final PageController _bottomPageController = PageController(initialPage: 0);
  final PageController _shoePageController = PageController(initialPage: 0);

  @override
  void dispose() {
    _hatPageController.dispose();
    _topPageController.dispose();
    _bottomPageController.dispose();
    _shoePageController.dispose();
    _shakeController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadTutorialState() async {
    final step = await TutorialService.getCurrentStep();
    final isPaused = await TutorialService.isPaused();
    final isCompleted = await TutorialService.isCompleted();

    setState(() {
      _tutorialStep = step;
      // Si l'étape 4 est active et non en pause, démarrer les animations (seulement si chargement terminé)
      if (!_isInitialLoad && step == 4 && !isPaused && !isCompleted) {
        _startTutorialStep4Animations();
      }
    });
  }

  void _startTutorialStep4Animations() {
    // Ne pas démarrer les animations si le chargement n'est pas terminé
    if (_isInitialLoad) {
      return;
    }
    
    // Animation de shake : oscillation de -15 à +15 pixels, 4 cycles
    _shakeController.reset();
    _shakeController.repeat(reverse: true);
    // Arrêter après environ 2 secondes (4 cycles)
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted && _shakeController.isAnimating) {
        _shakeController.stop();
        _shakeController.reset();
      }
    });
    
    // Démarrer l'animation pulse seulement si le chargement est terminé
    if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  void _updateItemInCategory(ClothingItem updatedItem) {
    // Mettre à jour dans le service
    WardrobeService.updateItem(updatedItem);
    setState(() {}); // Rafraîchir l'interface
  }

  void _showClothingEditor(BuildContext context, ClothingItem item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ClothingEditorSheet(
        initialItem: item,
        onUpdate: (updatedItem) {
          setState(() {
            _updateItemInCategory(updatedItem);
          });
        },
      ),
    );
  }


  Future<void> _signOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la déconnexion : ${e.toString()}')),
        );
      }
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _saveOutfit() async {
    // Récupérer les vêtements actuellement sélectionnés
    final hat = _getSelectedItem(hatItems, selectedHatIndex);
    final top = _getSelectedItem(topItems, selectedTopIndex);
    final bottom = _getSelectedItem(bottomItems, selectedBottomIndex);
    final shoe = _getSelectedItem(shoeItems, selectedShoeIndex);

    // Créer la liste des vêtements (uniquement ceux qui sont sélectionnés)
    final List<ClothingItem> outfitItems = [];
    final List<String> clothingIds = [];
    if (hat != null) {
      outfitItems.add(hat);
      clothingIds.add(hat.id);
    }
    if (top != null) {
      outfitItems.add(top);
      clothingIds.add(top.id);
    }
    if (bottom != null) {
      outfitItems.add(bottom);
      clothingIds.add(bottom.id);
    }
    if (shoe != null) {
      outfitItems.add(shoe);
      clothingIds.add(shoe.id);
    }

    if (outfitItems.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez sélectionner au moins un vêtement'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Dialog pour nom et catégorie
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    String selectedCategory = 'Quotidien';

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            'Sauvegarder la tenue',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Nom de la tenue',
                      border: const OutlineInputBorder(),
                      labelStyle: GoogleFonts.poppins(),
                    ),
                    style: GoogleFonts.poppins(),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer un nom';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Catégorie',
                      border: const OutlineInputBorder(),
                      labelStyle: GoogleFonts.poppins(),
                    ),
                    initialValue: selectedCategory,
                    items: const [
                      DropdownMenuItem(value: 'Quotidien', child: Text('Quotidien')),
                      DropdownMenuItem(value: 'Soirée', child: Text('Soirée')),
                      DropdownMenuItem(value: 'Sport', child: Text('Sport')),
                      DropdownMenuItem(value: 'Travail', child: Text('Travail')),
                    ],
                    onChanged: (value) {
                      setDialogState(() {
                        selectedCategory = value ?? 'Quotidien';
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Annuler', style: GoogleFonts.poppins()),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context, {
                    'name': nameController.text.trim(),
                    'category': selectedCategory,
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
              ),
              child: Text('Sauvegarder', style: GoogleFonts.poppins()),
            ),
          ],
        ),
      ),
    );

    if (result != null && context.mounted) {
      // Créer la tenue sauvegardée
      final savedOutfit = SavedOutfit(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: result['name']!,
        category: result['category']!,
        imagePath: _isMale == true 
            ? 'assets/images/mannequin homme.png' 
            : 'assets/images/mannequin femme.png',
        clothingIds: clothingIds,
        date: DateTime.now(),
      );

      // Sauvegarder
      await OutfitService.saveOutfit(savedOutfit);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Tenue sauvegardée !',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _shareOutfit() async {
    // Récupérer les vêtements actuellement sélectionnés
    final hat = _getSelectedItem(hatItems, selectedHatIndex);
    final top = _getSelectedItem(topItems, selectedTopIndex);
    final bottom = _getSelectedItem(bottomItems, selectedBottomIndex);
    final shoe = _getSelectedItem(shoeItems, selectedShoeIndex);

    // Créer la liste des vêtements (uniquement ceux qui sont sélectionnés)
    final List<ClothingItem> outfitItems = [];
    if (hat != null) outfitItems.add(hat);
    if (top != null) outfitItems.add(top);
    if (bottom != null) outfitItems.add(bottom);
    if (shoe != null) outfitItems.add(shoe);

    if (outfitItems.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez sélectionner au moins un vêtement'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Récupérer le pseudo de l'utilisateur
    final pseudo = userPseudo ?? await UserPreferences.getPseudo() ?? 'Anonyme';

    // Créer le post
    final post = OutfitPost(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      imagePath: _isMale == true 
          ? 'assets/images/mannequin homme.png' 
          : 'assets/images/mannequin femme.png',
      pseudo: pseudo,
      clothingItems: outfitItems,
      date: DateTime.now(),
      likes: 0,
    );

    // Ajouter le post au Hub
    HubService.addPost(post);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Tenue partagée anonymement dans le Hub'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showOutfitSummaryModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF9FAFB),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Titre
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                'Résumé de la Tenue',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1F2937),
                ),
              ),
            ),
            // Prévisualisation du mannequin
            Container(
              height: 350,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _buildMannequinPreview(),
              ),
            ),
            const SizedBox(height: 24),
            // Boutons d'action
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _saveOutfit();
                      },
                      icon: const Icon(Icons.bookmark, color: Colors.white),
                      label: Text(
                        '💾 Sauvegarder',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6C63FF),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _shareOutfit();
                      },
                      icon: const Icon(Icons.share, color: Color(0xFF6C63FF)),
                      label: Text(
                        '📱 Partager sur le Hub',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF6C63FF),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF6C63FF), width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMannequinPreview() {
    final hat = _getSelectedItem(hatItems, selectedHatIndex);
    final top = _getSelectedItem(topItems, selectedTopIndex);
    final bottom = _getSelectedItem(bottomItems, selectedBottomIndex);
    final shoe = _getSelectedItem(shoeItems, selectedShoeIndex);

    // Dimensions pour la prévisualisation (plus petites)
    const previewWidth = 300.0;
    const previewHeight = 350.0;
    const scaleFactor = 0.7; // Facteur de réduction

    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: previewWidth,
        height: previewHeight,
        child: Stack(
          children: [
            // Image de fond du mannequin
            Positioned.fill(
              child: _isMale == null
                  ? Container(color: Colors.white)
                  : Image.asset(
                      _isMale! ? 'assets/images/mannequin homme.png' : 'assets/images/mannequin femme.png',
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                      errorBuilder: (c, o, s) => Center(
                        child: Icon(
                          Icons.broken_image,
                          size: 30,
                          color: Colors.grey[400],
                        ),
                      ),
                    ),
            ),
            // Chapeau
            if (hat != null)
              Positioned(
                top: previewHeight * 0.07,
                left: previewWidth * 0.5 - (70 * scaleFactor),
                child: _overlayImage(
                  hat,
                  width: 140 * scaleFactor,
                  height: 110 * scaleFactor,
                ),
              ),
            // Haut
            if (top != null)
              Positioned(
                top: previewHeight * 0.18,
                left: previewWidth * 0.5 - (previewWidth * 0.30 * scaleFactor),
                width: previewWidth * 0.60 * scaleFactor,
                height: previewHeight * 0.30 * scaleFactor,
                child: Align(
                  alignment: Alignment.center,
                  child: _overlayImage(
                    top,
                    width: previewWidth * 0.60 * scaleFactor,
                    height: previewHeight * 0.30 * scaleFactor,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            // Bas
            if (bottom != null)
              Positioned(
                top: previewHeight * 0.48,
                left: previewWidth * 0.5 - (previewWidth * 0.225 * scaleFactor),
                width: previewWidth * 0.45 * scaleFactor,
                height: previewHeight * 0.42 * scaleFactor,
                child: Align(
                  alignment: Alignment.center,
                  child: _overlayImage(
                    bottom,
                    width: previewWidth * 0.45 * scaleFactor,
                    height: previewHeight * 0.42 * scaleFactor,
                    fit: BoxFit.fitWidth,
                  ),
                ),
              ),
            // Chaussures
            if (shoe != null)
              Positioned(
                bottom: previewHeight * 0.02,
                left: previewWidth * 0.5 - (previewWidth * 0.20 * scaleFactor),
                width: previewWidth * 0.40 * scaleFactor,
                height: previewHeight * 0.10 * scaleFactor,
                child: Align(
                  alignment: Alignment.center,
                  child: _overlayImage(
                    shoe,
                    width: previewWidth * 0.40 * scaleFactor,
                    height: previewHeight * 0.10 * scaleFactor,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(userPseudo != null ? 'Dressing de $userPseudo' : 'Mon Dressing'),
        actions: [
          if (_selectedIndex == 1)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showAddItemDialog(context),
              tooltip: 'Ajouter un article',
            ),
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            onPressed: () => _signOut(context),
            tooltip: 'Déconnexion',
          ),
        ],
      ),
      body: _buildCurrentPage(),
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => _showOutfitSummaryModal(context),
              backgroundColor: const Color(0xFF6C63FF),
              icon: const Icon(Icons.checkroom, color: Colors.white),
              label: Text(
                'Ma Tenue',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            )
          : null,
      bottomNavigationBar: _buildFloatingNavBar(),
    );
  }

  Widget _buildCurrentPage() {
    // Utiliser IndexedStack pour conserver l'état des pages
    return IndexedStack(
      index: _selectedIndex,
      children: [
        const ProfilePage(key: ValueKey('profile')),          // Index 0 : Profil
        _buildOutfitConfigurator(),                            // Index 1 : Dressing
        const HubPage(key: ValueKey('hub')),                  // Index 2 : Hub
      ],
    );
  }

  Widget _buildFloatingNavBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.person, 0, 'Profil'),
          _buildNavItem(Icons.checkroom, 1, 'Dressing'),
          _buildNavItem(Icons.phone_iphone, 2, 'Hub'),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, int index, String label) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onItemTapped(index),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: isSelected ? const Color(0xFF6C63FF) : Colors.grey[400],
                  size: isSelected ? 28 : 24,
                ),
                if (isSelected) ...[
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF6C63FF),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOutfitConfigurator() {
    return RepaintBoundary(
      key: _outfitConfiguratorKey,
      child: _buildOutfitConfiguratorContent(),
    );
  }

  Widget _buildOutfitConfiguratorContent() {
    final mediaQuery = MediaQuery.of(context);
    final bottomOffset = kBottomNavigationBarHeight + 24 + mediaQuery.padding.bottom;
    final size = mediaQuery.size;
    final scaleFactor = 1.0; // Ajuste globalement l'échelle si besoin
    final hat = _getSelectedItem(hatItems, selectedHatIndex);
    final top = _getSelectedItem(topItems, selectedTopIndex);
    final bottom = _getSelectedItem(bottomItems, selectedBottomIndex);
    final shoe = _getSelectedItem(shoeItems, selectedShoeIndex);

    return Stack(
      children: [
        // Désactiver le scroll vertical pendant l'étape 4 du tutoriel
        if (_tutorialStep == 4 && !_hasSwipedInTutorialStep4)
          Positioned.fill(
            child: GestureDetector(
              onVerticalDragUpdate: (_) {}, // Bloque le scroll vertical
              child: Container(color: Colors.transparent),
            ),
          ),
        Positioned.fill(
          child: _isMale == null
              ? Container(color: Colors.white)
              : Image.asset(
                  _isMale! ? 'assets/images/mannequin homme.png' : 'assets/images/mannequin femme.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  errorBuilder: (c, o, s) => Center(
                    child: Icon(
                      Icons.broken_image,
                      size: 50,
                      color: Colors.red,
                    ),
                  ),
                ),
        ),
        // Message de succès après le premier swipe
        if (_showSuccessMessage)
          Positioned(
            top: mediaQuery.padding.top + 20,
            left: 0,
            right: 0,
            child: Center(
              child: AnimatedOpacity(
                opacity: _showSuccessMessage ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    'Super ! Vous avez trouvé le geste !',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (hat != null)
          Positioned(
            top: size.height * 0.07,
            left: size.width * 0.5 - (70 * scaleFactor),
            child: GestureDetector(
              onLongPress: () => _showClothingEditor(context, hat),
              child: _overlayImage(hat, width: 140 * scaleFactor, height: 110 * scaleFactor),
            ),
          ),
        if (top != null)
          Positioned(
            top: size.height * 0.18,
            left: size.width * 0.5 - (0.30 * size.width * scaleFactor),
            width: size.width * 0.60 * scaleFactor,
            height: size.height * 0.30 * scaleFactor,
            child: Align(
              alignment: Alignment.center,
              child: GestureDetector(
                onLongPress: () => _showClothingEditor(context, top),
                child: AnimatedBuilder(
                  animation: _shakeController,
                  builder: (context, child) {
                    // Appliquer l'animation de shake uniquement pendant l'étape 4 du tutoriel et si le chargement est terminé
                    final offsetX = (!_isInitialLoad && _tutorialStep == 4 && !_hasSwipedInTutorialStep4)
                        ? _shakeAnimation.value
                        : 0.0;
                    return Transform.translate(
                      offset: Offset(offsetX, 0),
                      child: child,
                    );
                  },
                  child: _overlayImage(
                    top,
                    width: size.width * 0.60 * scaleFactor,
                    height: size.height * 0.30 * scaleFactor,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            ),
          ),
        if (bottom != null)
          Positioned(
            top: size.height * 0.48,
            left: size.width * 0.5 - (0.225 * size.width * scaleFactor),
            width: size.width * 0.45 * scaleFactor,
            height: size.height * 0.42 * scaleFactor,
            child: Align(
              alignment: Alignment.center,
              child: GestureDetector(
                onLongPress: () => _showClothingEditor(context, bottom),
                child: _overlayImage(
                  bottom,
                  width: size.width * 0.45 * scaleFactor,
                  height: size.height * 0.42 * scaleFactor,
                  fit: BoxFit.fitWidth,
                ),
              ),
            ),
          ),
        if (shoe != null)
          Positioned(
            bottom: bottomOffset + size.height * 0.02,
            left: size.width * 0.5 - (0.20 * size.width * scaleFactor),
            width: size.width * 0.40 * scaleFactor,
            height: size.height * 0.10 * scaleFactor,
            child: Align(
              alignment: Alignment.center,
              child: GestureDetector(
                onLongPress: () => _showClothingEditor(context, shoe),
                child: _overlayImage(
                  shoe,
                  width: size.width * 0.40 * scaleFactor,
                  height: size.height * 0.10 * scaleFactor,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        // Carrousel Chapeau (en haut) - Swipe horizontal (gauche à droite)
        Positioned(
          left: 0, // Commence au bord gauche pour une zone de swipe maximale
          right: 0, // S'étend jusqu'au bord droit pour une zone de swipe maximale
          top: mediaQuery.padding.top + 64,
          height: 80,
          child: _buildSwipeableCarousel(
            items: hatItems,
            selectedIndex: selectedHatIndex,
            category: 'hat',
            pageController: _hatPageController,
          ),
        ),
        // Carrousel Haut - Swipe horizontal (gauche à droite)
        Positioned(
          left: 0, // Commence au bord gauche pour une zone de swipe maximale
          right: 0, // S'étend jusqu'au bord droit pour une zone de swipe maximale
          top: size.height * 0.35,
          height: 100,
          child: Stack(
            children: [
              _buildSwipeableCarousel(
                items: topItems,
                selectedIndex: selectedTopIndex,
                category: 'top',
                pageController: _topPageController,
              ),
              // Flèches indicatrices pour l'étape 4 du tutoriel
              if (_tutorialStep == 4 && !_hasSwipedInTutorialStep4)
                _buildTutorialStep4Arrows(size, topPosition: size.height * 0.35),
            ],
          ),
        ),
        // Carrousel Bas - Swipe horizontal (gauche à droite)
        Positioned(
          left: 0, // Commence au bord gauche pour une zone de swipe maximale
          right: 0, // S'étend jusqu'au bord droit pour une zone de swipe maximale
          top: size.height * 0.55,
          height: 100,
          child: _buildSwipeableCarousel(
            items: bottomItems,
            selectedIndex: selectedBottomIndex,
            category: 'bottom',
            pageController: _bottomPageController,
          ),
        ),
        // Carrousel Chaussures (en bas) - Swipe horizontal (gauche à droite)
        Positioned(
          left: 0, // Commence au bord gauche pour une zone de swipe maximale
          right: 0, // S'étend jusqu'au bord droit pour une zone de swipe maximale
          bottom: bottomOffset,
          height: 80,
          child: _buildSwipeableCarousel(
            items: shoeItems,
            selectedIndex: selectedShoeIndex,
            category: 'shoe',
            pageController: _shoePageController,
          ),
        ),
      ],
    );
  }

  void _onPageChanged(String category, int newIndex) {
    // Détecter le premier swipe réussi dans l'étape 4 du tutoriel
    if (_tutorialStep == 4 && !_hasSwipedInTutorialStep4 && newIndex != 0) {
      setState(() {
        _hasSwipedInTutorialStep4 = true;
        _showSuccessMessage = true;
      });

      // Arrêter les animations
      _shakeController.stop();
      _shakeController.reset();
      _pulseController.stop();

      // Masquer le message après 2 secondes
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _showSuccessMessage = false;
          });
          // Passer à l'étape suivante après un court délai
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              TutorialService.nextStep();
              _loadTutorialState();
            }
          });
        }
      });
    }

    setState(() {
      switch (category) {
        case 'hat':
          selectedHatIndex = newIndex;
          break;
        case 'top':
          selectedTopIndex = newIndex;
          break;
        case 'bottom':
          selectedBottomIndex = newIndex;
          break;
        case 'shoe':
          selectedShoeIndex = newIndex;
          break;
      }
    });
  }

  ClothingItem? _getSelectedItem(List<ClothingItem> items, int index) {
    if (items.isEmpty || index == 0) return null; // index 0 = vide
    final safeIndex = (index - 1) % items.length; // Décale de 1 car index 0 est vide
    return items[safeIndex];
  }

  Widget _buildSwipeableCarousel({
    required List<ClothingItem> items,
    required int selectedIndex,
    required String category,
    required PageController pageController,
  }) {
    // Nombre total d'éléments : 1 vide + nombre d'items
    final itemCount = items.length + 1;

    return Container(
      width: double.infinity, // Occupe toute la largeur disponible pour un swipe fluide
      color: Colors.transparent,
      child: PageView.builder(
        controller: pageController,
        scrollDirection: Axis.horizontal, // Défilement horizontal (gauche à droite)
        itemCount: itemCount,
        onPageChanged: (index) => _onPageChanged(category, index),
        itemBuilder: (context, index) {
          // Index 0 = emplacement vide (retirer le vêtement)
          if (index == 0) {
            return Container(
              color: Colors.transparent,
            );
          }

          // Index 1+ correspond aux vêtements (index - 1 dans la liste)
          final itemIndex = index - 1;
          if (itemIndex >= items.length) {
            return Container(color: Colors.transparent);
          }

          final item = items[itemIndex];
          return Center(
            child: _buildClothingItemImage(item),
          );
        },
      ),
    );
  }

  Widget _buildTutorialStep4Arrows(Size screenSize, {required double topPosition}) {
    // Ne pas afficher les animations si le chargement n'est pas terminé
    if (_isInitialLoad) {
      return const SizedBox.shrink();
    }
    
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Stack(
            children: [
              // Flèche gauche
              Positioned(
                left: 16,
                top: topPosition + 35,
                child: Opacity(
                  opacity: _pulseAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.chevron_left,
                      color: Color(0xFF6C63FF),
                      size: 32,
                    ),
                  ),
                ),
              ),
              // Flèche droite
              Positioned(
                right: 16,
                top: topPosition + 35,
                child: Opacity(
                  opacity: _pulseAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.chevron_right,
                      color: Color(0xFF6C63FF),
                      size: 32,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildClothingItemImage(ClothingItem item) {
    final isAsset = item.imagePath.startsWith('assets/');
    
    Widget imageWidget;
    if (isAsset) {
      imageWidget = Image.asset(
        item.imagePath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      );
    } else if (kIsWeb) {
      imageWidget = Image.network(
        item.imagePath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      );
    } else {
      imageWidget = Image.file(
        File(item.imagePath),
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      );
    }

    return imageWidget;
  }

  Widget _placeholderThumb({double size = 40}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Icon(Icons.image_not_supported, color: Colors.grey[400], size: size * 0.6),
    );
  }

  Widget _overlayImage(ClothingItem item, {double width = 120, double height = 120, BoxFit fit = BoxFit.contain}) {
    final isAsset = item.imagePath.startsWith('assets/');
    // Calculer la résolution de cache optimale (max 2x la taille d'affichage pour qualité)
    final cacheWidth = (width * 2).round();
    final cacheHeight = (height * 2).round();
    
    final imageWidget = isAsset
        ? Image.asset(
            item.imagePath,
            width: width,
            height: height,
            fit: fit,
            cacheWidth: cacheWidth,
            cacheHeight: cacheHeight,
            errorBuilder: (context, error, stackTrace) => _placeholderThumb(size: width),
          )
        : kIsWeb
            ? Image.network(
                item.imagePath,
                width: width,
                height: height,
                fit: fit,
                cacheWidth: cacheWidth,
                cacheHeight: cacheHeight,
                errorBuilder: (context, error, stackTrace) => _placeholderThumb(size: width),
              )
            : Image.file(
                File(item.imagePath),
                width: width,
                height: height,
                fit: fit,
                cacheWidth: cacheWidth,
                cacheHeight: cacheHeight,
                errorBuilder: (context, error, stackTrace) => _placeholderThumb(size: width),
              );
    
    // Appliquer les transformations avec Transform
    return Transform(
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.001) // Active la perspective (point de fuite)
        ..translateByDouble(item.dx, item.dy, 0.0, 0.0) // Déplacement (x, y, z, w)
        ..rotateX(item.tiltX) // Inclinaison avant/arrière (3D)
        ..rotateZ(item.rotation) // Rotation plan 2D
        ..scaleByDouble(item.scale, item.scale, item.scale, 1.0), // Zoom uniforme (x, y, z, w)
      alignment: Alignment.center, // Pivot central indispensable
      child: imageWidget,
    );
  }


  void _showAddItemDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    String itemName = '';
    String selectedCategory = 'Tête';
    String? selectedLayer;
    XFile? selectedImage;
    bool useAI = false;
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final mediaQuery = MediaQuery.of(context);
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.9,
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: mediaQuery.viewInsets.bottom,
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 12, bottom: 16),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                          const Text(
                            'Ajouter un article',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Zone image
                          GestureDetector(
                            onTap: () async {
                              final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
                              if (picked != null) {
                                setModalState(() {
                                  selectedImage = picked;
                                });
                              }
                            },
                            child: Container(
                              width: double.infinity,
                              height: 160,
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: selectedImage == null
                                      ? Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: const [
                                            Icon(Icons.photo_camera, size: 36, color: Colors.grey),
                                            SizedBox(height: 8),
                                            Text('Ajouter une photo', style: TextStyle(color: Colors.grey)),
                                          ],
                                        )
                                      : Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(12),
                                              child: kIsWeb
                                                  ? Image.network(
                                                      selectedImage!.path,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (context, error, stackTrace) {
                                                        return Container(
                                                          color: Colors.grey[200],
                                                          child: const Icon(
                                                            Icons.image_not_supported,
                                                            size: 48,
                                                            color: Colors.grey,
                                                          ),
                                                        );
                                                      },
                                                    )
                                                  : Image.file(
                                                      File(selectedImage!.path),
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (context, error, stackTrace) {
                                                        return Container(
                                                          color: Colors.grey[200],
                                                          child: const Icon(
                                                            Icons.image_not_supported,
                                                            size: 48,
                                                            color: Colors.grey,
                                                          ),
                                                        );
                                                      },
                                                    ),
                                            ),
                                            Positioned(
                                              top: 8,
                                              right: 8,
                                              child: GestureDetector(
                                                onTap: () {
                                                  setModalState(() {
                                                    selectedImage = null;
                                                  });
                                                },
                                                child: Container(
                                                  padding: const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black.withValues(alpha: 0.5),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(Icons.close, color: Colors.white, size: 18),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Switch pour le détourage IA
                          SwitchListTile(
                            title: const Text('✨ Détourer automatiquement (IA)'),
                            subtitle: const Text('Supprime le fond de l\'image avec l\'IA'),
                            value: useAI,
                            onChanged: (value) {
                              setModalState(() {
                                useAI = value;
                              });
                            },
                            activeThumbColor: Colors.deepPurple,
                          ),
                          const SizedBox(height: 16),
                          // Champ 1 : Nom du vêtement
                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'Nom du vêtement',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.label),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Veuillez entrer un nom';
                              }
                              return null;
                            },
                            onSaved: (value) {
                              itemName = value ?? '';
                            },
                          ),
                          const SizedBox(height: 16),
                          // Champ 2 : Catégorie
                          DropdownButtonFormField<String>(
                            decoration: const InputDecoration(
                              labelText: 'Catégorie',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.category),
                            ),
                            initialValue: selectedCategory,
                            items: const [
                              DropdownMenuItem(value: 'Tête', child: Text('Tête')),
                              DropdownMenuItem(value: 'Haut', child: Text('Haut')),
                              DropdownMenuItem(value: 'Bas', child: Text('Bas')),
                              DropdownMenuItem(value: 'Chaussures', child: Text('Chaussures')),
                            ],
                            onChanged: (value) {
                              setModalState(() {
                                selectedCategory = value ?? 'Tête';
                                if (selectedCategory != 'Haut') {
                                  selectedLayer = null;
                                }
                              });
                            },
                          ),
                          // Logique conditionnelle : Si catégorie = "Haut"
                          if (selectedCategory == 'Haut') ...[
                            const SizedBox(height: 24),
                            const Text(
                              'Choisir la couche :',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                ChoiceChip(
                                  label: const Text('Couche 1 (T-shirt/Chemise)'),
                                  selected: selectedLayer == 'Couche 1',
                                  onSelected: (selected) {
                                    setModalState(() {
                                      selectedLayer = selected ? 'Couche 1' : null;
                                    });
                                  },
                                  selectedColor: Colors.deepPurple,
                                ),
                                ChoiceChip(
                                  label: const Text('Couche 2 (Pull/Sweat/Veste légère)'),
                                  selected: selectedLayer == 'Couche 2',
                                  onSelected: (selected) {
                                    setModalState(() {
                                      selectedLayer = selected ? 'Couche 2' : null;
                                    });
                                  },
                                  selectedColor: Colors.deepPurple,
                                ),
                                ChoiceChip(
                                  label: const Text('Couche 3 (Manteau/Polaire)'),
                                  selected: selectedLayer == 'Couche 3',
                                  onSelected: (selected) {
                                    setModalState(() {
                                      selectedLayer = selected ? 'Couche 3' : null;
                                    });
                                  },
                                  selectedColor: Colors.deepPurple,
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 24),
                          // Bouton Enregistrer
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isProcessing
                                  ? null
                                  : () async {
                                      if (formKey.currentState!.validate()) {
                                        // Validation spéciale pour les hauts
                                        if (selectedCategory == 'Haut' && selectedLayer == null) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Veuillez choisir une couche pour le haut'),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                          return;
                                        }
                                        
                                        formKey.currentState!.save();
                                        
                                        String finalImagePath = selectedImage?.path ?? WardrobeService.getDefaultAssetForCategory(selectedCategory);
                                        
                                        // Traitement IA si activé et si une image a été sélectionnée
                                        if (useAI && selectedImage != null && !kIsWeb) {
                                          setModalState(() {
                                            isProcessing = true;
                                          });
                                          
                                          try {
                                            final originalFile = File(selectedImage!.path);
                                            final bytes = await RemoveBgService.removeBackground(originalFile);
                                            
                                            if (bytes != null) {
                                              final dir = await getTemporaryDirectory();
                                              final processed = File('${dir.path}/processed_${DateTime.now().millisecondsSinceEpoch}.png');
                                              await processed.writeAsBytes(bytes);
                                              finalImagePath = processed.path;
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(
                                                  content: Text('Erreur lors du détourage : ${e.toString()}'),
                                                  backgroundColor: Colors.orange,
                                                ),
                                              );
                                            }
                                            // On garde l'image originale en cas d'erreur
                                          }
                                          
                                          setModalState(() {
                                            isProcessing = false;
                                          });
                                        }
                                        
                                        if (!context.mounted) return;
                                        
                                        final item = ClothingItem(
                                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                                          name: itemName,
                                          category: selectedCategory,
                                          subCategory: selectedLayer,
                                          imagePath: finalImagePath,
                                        );
                                        WardrobeService.addItem(item);
                                        setState(() {}); // Rafraîchir l'interface
                                        
                                        Navigator.pop(context);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Article ajouté avec succès'),
                                              backgroundColor: Colors.green,
                                            ),
                                          );
                                        }
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                disabledBackgroundColor: Colors.grey,
                              ),
                              child: isProcessing
                                  ? const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        ),
                                        SizedBox(width: 12),
                                        Text('Détourage en cours...'),
                                      ],
                                    )
                                  : const Text('Enregistrer'),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            );
          },
        );
                                  },
    );
  }
}

