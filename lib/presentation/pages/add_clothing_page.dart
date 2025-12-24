import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/clothing_item.dart';
import '../../services/wardrobe_service.dart';
import '../../services/remove_bg_service.dart';

class AddClothingPage extends StatefulWidget {
  const AddClothingPage({super.key});

  @override
  State<AddClothingPage> createState() => _AddClothingPageState();
}

class _AddClothingPageState extends State<AddClothingPage> {
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;
  Uint8List? _processedImageBytes;
  File? _processedImageFile;
  bool _isProcessing = false;

  String? _selectedMainCategory;
  String? _selectedSubCategory;
  final TextEditingController _referenceController = TextEditingController();

  // Sous-catégories par catégorie principale
  final Map<String, List<String>> _subCategories = {
    'Hauts': ['T-shirt', 'Chemise', 'Pull', 'Veste'],
    'Bas': ['Jean', 'Pantalon', 'Short', 'Jupe'],
    'Chaussures': ['Baskets', 'Bottes', 'Ville'],
    'Accessoires': ['Casquette', 'Sac', 'Montre'],
  };

  // Références mockées (sera remplacé par une vraie API)
  final Map<String, Map<String, dynamic>> _referenceDatabase = {
    'ZARA-123': {
      'name': 'T-shirt Zara',
      'category': 'Hauts',
      'subCategory': 'T-shirt',
      'imageUrl': null, // Placeholder
    },
    'H&M-456': {
      'name': 'Jean H&M',
      'category': 'Bas',
      'subCategory': 'Jean',
      'imageUrl': null,
    },
  };

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Ajouter un vêtement',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: const Color(0xFF1F2937),
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xFF1F2937)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Section Recherche par référence
            _buildReferenceSearchSection(),
            const SizedBox(height: 24),
            // Section Image
            _buildImageSection(),
            const SizedBox(height: 24),
            // Bouton Détourer
            if (_selectedImage != null && _processedImageBytes == null)
              _buildRemoveBgButton(),
            const SizedBox(height: 24),
            // Catégorie principale
            _buildMainCategoryDropdown(),
            const SizedBox(height: 16),
            // Sous-catégorie
            if (_selectedMainCategory != null) _buildSubCategoryDropdown(),
            const SizedBox(height: 32),
            // Bouton Ajouter
            _buildAddButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildImageSection() {
    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _processedImageBytes != null
            ? Image.memory(
                _processedImageBytes!,
                fit: BoxFit.cover,
                width: double.infinity,
              )
            : _selectedImage != null
                ? Image.file(
                    File(_selectedImage!.path),
                    fit: BoxFit.cover,
                    width: double.infinity,
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Aucune image sélectionnée',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Galerie'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6C63FF),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Caméra'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF6C63FF),
                              side: const BorderSide(color: Color(0xFF6C63FF)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildRemoveBgButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isProcessing ? null : _removeBackground,
        icon: _isProcessing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.cut),
        label: Text(
          _isProcessing ? 'Détourage en cours...' : 'Détourer (Remove.bg)',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6C63FF),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildMainCategoryDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Catégorie principale',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: DropdownButtonFormField<String>(
            initialValue: _selectedMainCategory,
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: InputBorder.none,
            ),
            hint: Text(
              'Sélectionner une catégorie',
              style: GoogleFonts.poppins(color: Colors.grey[600]),
            ),
            items: const [
              DropdownMenuItem(value: 'Hauts', child: Text('Hauts')),
              DropdownMenuItem(value: 'Bas', child: Text('Bas')),
              DropdownMenuItem(value: 'Chaussures', child: Text('Chaussures')),
              DropdownMenuItem(value: 'Accessoires', child: Text('Accessoires')),
            ],
            onChanged: (value) {
              setState(() {
                _selectedMainCategory = value;
                _selectedSubCategory = null; // Réinitialiser la sous-catégorie
              });
            },
            style: GoogleFonts.poppins(
              fontSize: 16,
              color: const Color(0xFF1F2937),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubCategoryDropdown() {
    final subCategories = _subCategories[_selectedMainCategory] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sous-catégorie',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: DropdownButtonFormField<String>(
            initialValue: _selectedSubCategory,
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: InputBorder.none,
            ),
            hint: Text(
              'Sélectionner une sous-catégorie',
              style: GoogleFonts.poppins(color: Colors.grey[600]),
            ),
            items: subCategories.map((subCat) {
              return DropdownMenuItem(
                value: subCat,
                child: Text(subCat),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedSubCategory = value;
              });
            },
            style: GoogleFonts.poppins(
              fontSize: 16,
              color: const Color(0xFF1F2937),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAddButton() {
    final isEnabled = _processedImageBytes != null &&
        _selectedMainCategory != null &&
        _selectedSubCategory != null;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isEnabled ? _addToWardrobe : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6C63FF),
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey[300],
          disabledForegroundColor: Colors.grey[600],
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Text(
          'Ajouter au Dressing',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          _selectedImage = image;
          _processedImageBytes = null;
          _processedImageFile = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la sélection de l\'image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _removeBackground() async {
    if (_selectedImage == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final imageFile = File(_selectedImage!.path);
      final bytes = await RemoveBgService.removeBackground(imageFile);

      if (bytes != null) {
        // Sauvegarder l'image détourée dans un fichier temporaire
        final dir = await getTemporaryDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final processedFile = File('${dir.path}/processed_$timestamp.png');
        await processedFile.writeAsBytes(bytes);

        setState(() {
          _processedImageBytes = bytes;
          _processedImageFile = processedFile;
          _isProcessing = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('✅ Image détourée avec succès'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      } else {
        setState(() {
          _isProcessing = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Erreur lors du détourage. Veuillez réessayer.'),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  Future<void> _addToWardrobe() async {
    if (_processedImageFile == null ||
        _selectedMainCategory == null ||
        _selectedSubCategory == null) {
      return;
    }

    try {
      // Générer un ID unique
      final id = DateTime.now().millisecondsSinceEpoch.toString();

      // Créer le ClothingItem (la catégorie sera normalisée par WardrobeService)
      final item = ClothingItem(
        id: id,
        name: _selectedSubCategory!,
        category: _selectedMainCategory!, // WardrobeService normalisera 'Accessoires' -> 'Tête' et 'Hauts' -> 'Haut'
        subCategory: _selectedSubCategory,
        imagePath: _processedImageFile!.path,
      );

      // Ajouter au service
      WardrobeService.addItem(item);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ $_selectedSubCategory ajouté au dressing',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 2),
          ),
        );

        // Fermer la page
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'ajout: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  Widget _buildReferenceSearchSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.search, color: Color(0xFF6C63FF)),
              const SizedBox(width: 8),
              Text(
                'Ajouter par Référence',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: const Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _referenceController,
            decoration: InputDecoration(
              hintText: 'Ex: ZARA-123, H&M-456',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: const Icon(Icons.qr_code_scanner),
            ),
            onChanged: (value) {
              if (value.isNotEmpty) {
                _searchByReference(value);
              }
            },
          ),
        ],
      ),
    );
  }

  void _searchByReference(String reference) {
    final refData = _referenceDatabase[reference.toUpperCase()];
    if (refData != null) {
      setState(() {
        _selectedMainCategory = refData['category'];
        _selectedSubCategory = refData['subCategory'];
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Référence trouvée: ${refData['name']}',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Référence non trouvée: $reference',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }
}
