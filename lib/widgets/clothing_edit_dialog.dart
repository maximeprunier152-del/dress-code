import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../domain/clothing_item.dart';
import '../services/wardrobe_service.dart';

class ClothingEditDialog extends StatefulWidget {
  final ClothingItem item;
  final Function(ClothingItem) onSave;

  const ClothingEditDialog({
    super.key,
    required this.item,
    required this.onSave,
  });

  @override
  State<ClothingEditDialog> createState() => _ClothingEditDialogState();
}

class _ClothingEditDialogState extends State<ClothingEditDialog> {
  late TextEditingController _nameController;
  late String _selectedCategory;

  final List<String> _categories = ['Tête', 'Haut', 'Bas', 'Chaussures'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item.name);
    _selectedCategory = widget.item.category;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom ne peut pas être vide')),
      );
      return;
    }

    final updatedItem = widget.item.copyWith(
      name: _nameController.text.trim(),
      category: _selectedCategory,
    );

    // Mettre à jour dans le service
    WardrobeService.updateItem(updatedItem);
    widget.onSave(updatedItem);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Modifier le vêtement',
        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Nom',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            style: GoogleFonts.poppins(),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            decoration: InputDecoration(
              labelText: 'Catégorie',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: _categories.map((category) {
              return DropdownMenuItem(
                value: category,
                child: Text(category, style: GoogleFonts.poppins()),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedCategory = value;
                });
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Annuler', style: GoogleFonts.poppins()),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6C63FF),
            foregroundColor: Colors.white,
          ),
          child: Text('Enregistrer', style: GoogleFonts.poppins()),
        ),
      ],
    );
  }
}

