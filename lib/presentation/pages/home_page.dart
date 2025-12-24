import 'dart:async';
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
import '../../core/layout_config.dart';
import '../../services/remove_bg_service.dart';
import '../../services/user_preferences.dart';
import '../../services/outfit_service.dart';
import '../../services/wardrobe_service.dart';
import '../../services/tutorial_service.dart';
import '../../services/laundry_service.dart';
import '../../services/weather_service.dart';
import '../../services/fashion_critic_service.dart';
import '../../widgets/clothing_editor.dart';
import '../../widgets/tutorial_overlay.dart';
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
  final GlobalKey _floatingActionButtonKey = GlobalKey(); // Pour le tutoriel Magic Dress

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
    // Vérifier et mettre à jour automatiquement les vêtements dont le lavage est terminé
    LaundryService.checkAndUpdateAvailableItems();
    // Vérifier périodiquement (toutes les minutes)
    Timer.periodic(const Duration(minutes: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      LaundryService.checkAndUpdateAvailableItems();
      setState(() {}); // Rafraîchir l'UI si des vêtements sont maintenant disponibles
    });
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
    _magicDressController = AnimationController(
      duration: const Duration(milliseconds: 800),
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
    // Charger toutes les préférences en parallèle pour optimiser le temps de chargement
    final results = await Future.wait([
      if (widget.pseudo == null) UserPreferences.getPseudo() else Future.value(null),
      if (widget.height == null) UserPreferences.getHeight() else Future.value(null),
      if (widget.weight == null) UserPreferences.getWeight() else Future.value(null),
      UserPreferences.getGender(),
    ]);
    
    // Mettre à jour l'état une seule fois après toutes les lectures
    if (mounted) {
      setState(() {
        if (widget.pseudo == null && results[0] != null) {
          userPseudo = results[0] as String?;
        }
        if (widget.height == null && results[1] != null) {
          userHeight = results[1] as double;
        }
        if (widget.weight == null && results[2] != null) {
          userWeight = results[2] as double;
        }
        _isMale = results[3] as bool?;
        _isInitialLoad = false; // Chargement terminé, activer les animations si nécessaire
      });
    }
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

  // Animation controller pour Magic Dress
  late AnimationController _magicDressController;

  @override
  void dispose() {
    _hatPageController.dispose();
    _topPageController.dispose();
    _bottomPageController.dispose();
    _shoePageController.dispose();
    _shakeController.dispose();
    _pulseController.dispose();
    _magicDressController.dispose();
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
        onWash: (washedItem) {
          setState(() {
            _updateItemInCategory(washedItem);
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  washedItem.isDirty
                      ? 'Vêtement mis en lavage. Disponible dans: ${LaundryService.formatTimeRemaining(LaundryService.getTimeUntilAvailable(washedItem))}'
                      : 'Vêtement propre !',
                ),
                backgroundColor: washedItem.isDirty ? Colors.orange : Colors.green,
              ),
            );
          }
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
    final hat = _getSelectedItem(hatItems, selectedHatIndex, category: 'hat');
    final top = _getSelectedItem(topItems, selectedTopIndex, category: 'top');
    final bottom = _getSelectedItem(bottomItems, selectedBottomIndex, category: 'bottom');
    final shoe = _getSelectedItem(shoeItems, selectedShoeIndex, category: 'shoe');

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
    final hat = _getSelectedItem(hatItems, selectedHatIndex, category: 'hat');
    final top = _getSelectedItem(topItems, selectedTopIndex, category: 'top');
    final bottom = _getSelectedItem(bottomItems, selectedBottomIndex, category: 'bottom');
    final shoe = _getSelectedItem(shoeItems, selectedShoeIndex, category: 'shoe');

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
                  // Bouton Magic Dress
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _magicDress();
                      },
                      icon: const Icon(Icons.auto_awesome, color: Colors.white),
                      label: Text(
                        '✨ Magic Dress',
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
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _showFashionCritic(context),
                      icon: const Icon(Icons.star, color: Color(0xFF6C63FF)),
                      label: Text(
                        '🎯 Juger mon Style',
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
    final hat = _getSelectedItem(hatItems, selectedHatIndex, category: 'hat');
    final top = _getSelectedItem(topItems, selectedTopIndex, category: 'top');
    final bottom = _getSelectedItem(bottomItems, selectedBottomIndex, category: 'bottom');
    final shoe = _getSelectedItem(shoeItems, selectedShoeIndex, category: 'shoe');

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
                top: previewHeight * LayoutConfig.hatTopPadding,
                left: previewWidth * 0.5 - (LayoutConfig.hatLeftOffset * scaleFactor),
                child: _overlayImage(
                  hat,
                  width: 140 * scaleFactor,
                  height: 110 * scaleFactor,
                ),
              ),
            // Haut
            if (top != null)
              Positioned(
                top: previewHeight * LayoutConfig.torsoTopPadding,
                left: previewWidth * 0.5 - (previewWidth * LayoutConfig.torsoLeftOffset * scaleFactor),
                width: previewWidth * LayoutConfig.torsoWidthFactor * scaleFactor,
                height: previewHeight * LayoutConfig.torsoHeightFactor * scaleFactor,
                child: Align(
                  alignment: Alignment.center,
                  child: _overlayImage(
                    top,
                    width: previewWidth * LayoutConfig.torsoWidthFactor * scaleFactor,
                    height: previewHeight * LayoutConfig.torsoHeightFactor * scaleFactor,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            // Bas
            if (bottom != null)
              Positioned(
                top: previewHeight * LayoutConfig.legsTopPadding,
                left: previewWidth * 0.5 - (previewWidth * LayoutConfig.legsLeftOffset * scaleFactor),
                width: previewWidth * LayoutConfig.legsWidthFactor * scaleFactor,
                height: previewHeight * LayoutConfig.legsHeightFactor * scaleFactor,
                child: Align(
                  alignment: Alignment.center,
                  child: _overlayImage(
                    bottom,
                    width: previewWidth * LayoutConfig.legsWidthFactor * scaleFactor,
                    height: previewHeight * LayoutConfig.legsHeightFactor * scaleFactor,
                    fit: BoxFit.fitWidth,
                  ),
                ),
              ),
            // Chaussures
            if (shoe != null)
              Positioned(
                bottom: previewHeight * LayoutConfig.shoesBottomPadding,
                left: previewWidth * 0.5 - (previewWidth * LayoutConfig.shoesLeftOffset * scaleFactor),
                width: previewWidth * LayoutConfig.shoesWidthFactor * scaleFactor,
                height: previewHeight * LayoutConfig.shoesHeightFactor * scaleFactor,
                child: Align(
                  alignment: Alignment.center,
                  child: _overlayImage(
                    shoe,
                    width: previewWidth * LayoutConfig.shoesWidthFactor * scaleFactor,
                    height: previewHeight * LayoutConfig.shoesHeightFactor * scaleFactor,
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
          ? TutorialOverlay(
              targetKey: _tutorialStep == 5 ? _floatingActionButtonKey : null,
              title: _tutorialStep == 5 ? 'Magic Dress' : '',
              description: _tutorialStep == 5
                  ? 'Cliquez sur "Ma Tenue" puis utilisez "Magic Dress" pour créer une tenue aléatoire si vous manquez d\'inspiration !'
                  : '',
              onNext: _tutorialStep == 5
                  ? () {
                      TutorialService.nextStep();
                      _loadTutorialState();
                    }
                  : null,
              onSkip: _tutorialStep == 5
                  ? () {
                      TutorialService.setCompleted(true);
                      _loadTutorialState();
                    }
                  : null,
              showControls: _tutorialStep == 5,
              progress: _tutorialStep == 5 ? 5 / TutorialService.totalSteps : 0.0,
              child: FloatingActionButton.extended(
                key: _floatingActionButtonKey,
                onPressed: () {
                  _showOutfitSummaryModal(context);
                  // Si on est à l'étape 5 du tutoriel, passer à l'étape suivante après avoir cliqué
                  if (_tutorialStep == 5) {
                    Future.delayed(const Duration(milliseconds: 500), () {
                      TutorialService.nextStep();
                      _loadTutorialState();
                    });
                  }
                },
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
    
    // Logique pour forcer l'affichage si un seul habit existe
    // Si un seul habit dans une catégorie, forcer son affichage (index 1)
    if (topItems.length == 1 && selectedTopIndex == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            selectedTopIndex = 1;
          });
          _topPageController.jumpToPage(1);
        }
      });
    }
    if (bottomItems.length == 1 && selectedBottomIndex == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            selectedBottomIndex = 1;
          });
          _bottomPageController.jumpToPage(1);
        }
      });
    }
    if (shoeItems.length == 1 && selectedShoeIndex == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            selectedShoeIndex = 1;
          });
          _shoePageController.jumpToPage(1);
        }
      });
    }
    
    final hat = _getSelectedItem(hatItems, selectedHatIndex, category: 'hat');
    final top = _getSelectedItem(topItems, selectedTopIndex, category: 'top');
    final bottom = _getSelectedItem(bottomItems, selectedBottomIndex, category: 'bottom');
    final shoe = _getSelectedItem(shoeItems, selectedShoeIndex, category: 'shoe');

    return Stack(
      children: [
        // Widget météo au-dessus du mannequin
        _buildWeatherWidget(),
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
                  errorBuilder: (context, error, stackTrace) {
                    debugPrint('❌ ERREUR MANNEQUIN: Impossible de charger l\'image du mannequin');
                    debugPrint('   Erreur: $error');
                    return Center(
                      child: Icon(
                        Icons.checkroom,
                        color: Colors.grey.withValues(alpha: 0.5),
                        size: 50,
                      ),
                    );
                  },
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
            top: size.height * LayoutConfig.hatTopPadding,
            left: size.width * 0.5 - (LayoutConfig.hatLeftOffset * scaleFactor),
            child: GestureDetector(
              onLongPress: () => _showClothingEditor(context, hat),
              child: _overlayImage(hat, width: 140 * scaleFactor, height: 110 * scaleFactor),
            ),
          ),
        if (top != null)
          Positioned(
            top: size.height * LayoutConfig.torsoTopPadding,
            left: size.width * 0.5 - (LayoutConfig.torsoLeftOffset * size.width * scaleFactor),
            width: size.width * LayoutConfig.torsoWidthFactor * scaleFactor,
            height: size.height * LayoutConfig.torsoHeightFactor * scaleFactor,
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
                    width: size.width * LayoutConfig.torsoWidthFactor * scaleFactor,
                    height: size.height * LayoutConfig.torsoHeightFactor * scaleFactor,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            ),
          ),
        if (bottom != null)
          Positioned(
            top: size.height * LayoutConfig.legsTopPadding,
            left: size.width * 0.5 - (LayoutConfig.legsLeftOffset * size.width * scaleFactor),
            width: size.width * LayoutConfig.legsWidthFactor * scaleFactor,
            height: size.height * LayoutConfig.legsHeightFactor * scaleFactor,
            child: Align(
              alignment: Alignment.center,
              child: GestureDetector(
                onLongPress: () => _showClothingEditor(context, bottom),
                child: _overlayImage(
                  bottom,
                  width: size.width * LayoutConfig.legsWidthFactor * scaleFactor,
                  height: size.height * LayoutConfig.legsHeightFactor * scaleFactor,
                  fit: BoxFit.fitWidth,
                ),
              ),
            ),
          ),
        if (shoe != null)
          Positioned(
            bottom: bottomOffset + size.height * LayoutConfig.shoesBottomPadding,
            left: size.width * 0.5 - (LayoutConfig.shoesLeftOffset * size.width * scaleFactor),
            width: size.width * LayoutConfig.shoesWidthFactor * scaleFactor,
            height: size.height * LayoutConfig.shoesHeightFactor * scaleFactor,
            child: Align(
              alignment: Alignment.center,
              child: GestureDetector(
                onLongPress: () => _showClothingEditor(context, shoe),
                child: _overlayImage(
                  shoe,
                  width: size.width * LayoutConfig.shoesWidthFactor * scaleFactor,
                  height: size.height * LayoutConfig.shoesHeightFactor * scaleFactor,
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

  ClothingItem? _getSelectedItem(List<ClothingItem> items, int index, {String? category}) {
    if (items.isEmpty) {
      // Si la liste est vide et que c'est pour les hauts, retourner le t-shirt par défaut
      if (category == 'Haut' || category == 'top') {
        return WardrobeService.defaultTshirt;
      }
      return null; // Pour les autres catégories, retourner null si vide
    }
    
    if (index == 0) return null; // index 0 = vide
    
    final safeIndex = (index - 1) % items.length; // Décale de 1 car index 0 est vide
    return items[safeIndex];
  }

  /// Magic Dress : Sélectionne aléatoirement des vêtements pour créer une tenue
  Future<void> _magicDress() async {
    // Démarrer l'animation
    _magicDressController.forward(from: 0.0);

    // Sélectionner aléatoirement un vêtement dans chaque catégorie
    // (index 0 = vide, donc on ajoute 1 pour avoir l'index dans le PageView)
    final random = DateTime.now().millisecondsSinceEpoch;

    // Chapeau (optionnel - 50% de chance)
    if (hatItems.isNotEmpty && (random % 2 == 0)) {
      final hatIndex = (random % hatItems.length) + 1; // +1 car index 0 = vide
      _hatPageController.animateToPage(
        hatIndex,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() {
        selectedHatIndex = hatIndex;
      });
    } else {
      _hatPageController.animateToPage(
        0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() {
        selectedHatIndex = 0;
      });
    }

    // Haut : Privilégier les habits de l'utilisateur, utiliser defaultTshirt si nécessaire
    if (topItems.isNotEmpty) {
      // Utiliser les vêtements de l'utilisateur
      final topIndex = ((random * 3) % topItems.length) + 1;
      _topPageController.animateToPage(
        topIndex,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
      setState(() {
        selectedTopIndex = topIndex;
      });
    } else {
      // Aucun vêtement utilisateur, utiliser le t-shirt par défaut (index 0 = affichage du default)
      _topPageController.animateToPage(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
      setState(() {
        selectedTopIndex = 0; // _getSelectedItem retournera defaultTshirt si topItems est vide
      });
    }

    // Bas (obligatoire si disponible)
    if (bottomItems.isNotEmpty) {
      final bottomIndex = ((random * 5) % bottomItems.length) + 1;
      _bottomPageController.animateToPage(
        bottomIndex,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
      setState(() {
        selectedBottomIndex = bottomIndex;
      });
    }

    // Chaussures (obligatoire si disponible)
    if (shoeItems.isNotEmpty) {
      final shoeIndex = ((random * 7) % shoeItems.length) + 1;
      _shoePageController.animateToPage(
        shoeIndex,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOut,
      );
      setState(() {
        selectedShoeIndex = shoeIndex;
      });
    }

    // Attendre la fin de l'animation
    await Future.delayed(const Duration(milliseconds: 800));
    _magicDressController.reverse();

    // Afficher le message de confirmation
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'IA Magic Dress : Votre nouvelle tenue est prête !',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF6C63FF),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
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
    final placeholder = _placeholderThumb(size: 40);
    
    Widget imageWidget;
    if (isAsset) {
      imageWidget = Image.asset(
        item.imagePath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('❌ ERREUR IMAGE: Impossible de charger ${item.imagePath}');
          debugPrint('   Item ID: ${item.id}, Nom: ${item.name}');
          debugPrint('   Erreur: $error');
          return placeholder;
        },
      );
    } else if (kIsWeb) {
      imageWidget = Image.network(
        item.imagePath,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return placeholder;
        },
        errorBuilder: (context, error, stackTrace) {
          debugPrint('❌ ERREUR IMAGE NETWORK: Impossible de charger ${item.imagePath}');
          debugPrint('   Item ID: ${item.id}, Nom: ${item.name}');
          debugPrint('   Erreur: $error');
          return placeholder;
        },
      );
    } else {
      imageWidget = Image.file(
        File(item.imagePath),
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('❌ ERREUR IMAGE FILE: Impossible de charger ${item.imagePath}');
          debugPrint('   Item ID: ${item.id}, Nom: ${item.name}');
          debugPrint('   Erreur: $error');
          return placeholder;
        },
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
    
    final placeholder = _placeholderThumb(size: width);
    
    final imageWidget = isAsset
        ? Image.asset(
            item.imagePath,
            width: width,
            height: height,
            fit: fit,
            cacheWidth: cacheWidth,
            cacheHeight: cacheHeight,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded || frame != null) {
                // Image chargée avec succès
                if (item.id == 'default_tshirt') {
                  debugPrint('✅ IMAGE CHARGÉE: ${item.imagePath} (defaultTshirt)');
                }
                return child;
              }
              return placeholder;
            },
            errorBuilder: (context, error, stackTrace) {
              // Message de débogage dans la console
              debugPrint('❌ ERREUR IMAGE: Impossible de charger ${item.imagePath}');
              debugPrint('   Item ID: ${item.id}, Nom: ${item.name}');
              debugPrint('   Erreur: $error');
              debugPrint('   StackTrace: $stackTrace');
              debugPrint('   Vérifiez que le fichier existe dans assets/images/');
              debugPrint('   Vérifiez que pubspec.yaml contient: assets: - assets/images/');
              return placeholder;
            },
          )
        : kIsWeb
            ? Image.network(
                item.imagePath,
                width: width,
                height: height,
                fit: fit,
                cacheWidth: cacheWidth,
                cacheHeight: cacheHeight,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return placeholder;
                },
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('❌ ERREUR IMAGE NETWORK: Impossible de charger ${item.imagePath}');
                  debugPrint('   Item ID: ${item.id}, Nom: ${item.name}');
                  debugPrint('   Erreur: $error');
                  return placeholder;
                },
              )
            : Image.file(
                File(item.imagePath),
                width: width,
                height: height,
                fit: fit,
                cacheWidth: cacheWidth,
                cacheHeight: cacheHeight,
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('❌ ERREUR IMAGE FILE: Impossible de charger ${item.imagePath}');
                  debugPrint('   Item ID: ${item.id}, Nom: ${item.name}');
                  debugPrint('   Erreur: $error');
                  return placeholder;
                },
              );
    
    // Appliquer le filtre grayscale si le vêtement est sale et non disponible
    final shouldApplyGrayscale = item.isDirty && !item.isAvailable;
    
    Widget finalImage = imageWidget;
    if (shouldApplyGrayscale) {
      // Matrice de filtre grayscale
      final grayscaleFilter = ColorFilter.matrix([
        0.2126, 0.7152, 0.0722, 0, 0, // Rouge
        0.2126, 0.7152, 0.0722, 0, 0, // Vert
        0.2126, 0.7152, 0.0722, 0, 0, // Bleu
        0, 0, 0, 1, 0, // Alpha
      ]);
      finalImage = ColorFiltered(
        colorFilter: grayscaleFilter,
        child: Opacity(
          opacity: 0.6, // Réduire l'opacité pour indiquer l'indisponibilité
          child: imageWidget,
        ),
      );
    }
    
    // Appliquer les transformations avec Transform
    return Transform(
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.001) // Active la perspective (point de fuite)
        ..translateByDouble(item.dx, item.dy, 0.0, 0.0) // Déplacement (x, y, z, w)
        ..rotateX(item.tiltX) // Inclinaison avant/arrière (3D)
        ..rotateZ(item.rotation) // Rotation plan 2D
        ..scaleByDouble(item.scale, item.scale, item.scale, 1.0), // Zoom uniforme (x, y, z, w)
      alignment: Alignment.center, // Pivot central indispensable
      child: finalImage,
    );
  }


  Widget _buildWeatherWidget() {
    return FutureBuilder<WeatherData>(
      future: WeatherService.getCurrentWeather(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }
        
        final weather = snapshot.data!;
        return Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              weather.displayText,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1F2937),
              ),
              textAlign: TextAlign.center,
            ),
          ),
        );
      },
    );
  }

  void _showFashionCritic(BuildContext context) {
    bool isNice = true;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final critique = FashionCriticService.critiqueOutfit(isNice: isNice);
          
          return AlertDialog(
            title: Text(
              'Critique de Mode IA',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Score
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Score',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${critique.score}/100',
                        style: GoogleFonts.poppins(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF6C63FF),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Feedback
                Text(
                  critique.feedback,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                // Toggle Nice/Sarcastic
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Gentil',
                      style: GoogleFonts.poppins(fontSize: 14),
                    ),
                    Switch(
                      value: isNice,
                      onChanged: (value) {
                        setDialogState(() {
                          isNice = value;
                        });
                      },
                      activeThumbColor: const Color(0xFF6C63FF),
                    ),
                    Text(
                      'Sarcastique',
                      style: GoogleFonts.poppins(fontSize: 14),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Fermer', style: GoogleFonts.poppins()),
              ),
            ],
          );
        },
      ),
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
                              if (!mounted) return;
                              final scaffoldMessenger = ScaffoldMessenger.of(context);
                              try {
                                final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
                                if (!mounted) return;
                                if (picked != null) {
                                  setModalState(() {
                                    selectedImage = picked;
                                  });
                                }
                              } catch (e) {
                                if (!mounted) return;
                                scaffoldMessenger.showSnackBar(
                                  SnackBar(
                                    content: Text('Erreur lors de la sélection de l\'image: ${e.toString()}'),
                                    backgroundColor: Colors.red,
                                    duration: const Duration(seconds: 4),
                                  ),
                                );
                                debugPrint('❌ ERREUR ImagePicker: $e');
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

