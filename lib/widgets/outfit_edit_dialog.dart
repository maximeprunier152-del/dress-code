import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../domain/saved_outfit.dart';

class OutfitEditDialog extends StatefulWidget {
  final SavedOutfit outfit;
  final Function(SavedOutfit) onSave;

  const OutfitEditDialog({
    super.key,
    required this.outfit,
    required this.onSave,
  });

  @override
  State<OutfitEditDialog> createState() => _OutfitEditDialogState();
}

class _OutfitEditDialogState extends State<OutfitEditDialog> {
  late TextEditingController _nameController;
  late TextEditingController _notesController;
  late String _selectedCategory;

  final List<String> _categories = ['Quotidien', 'Soirée', 'Sport', 'Travail'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.outfit.name);
    _notesController = TextEditingController(text: widget.outfit.notes ?? '');
    _selectedCategory = widget.outfit.category;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom ne peut pas être vide')),
      );
      return;
    }

    final updatedOutfit = widget.outfit.copyWith(
      name: _nameController.text.trim(),
      category: _selectedCategory,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    widget.onSave(updatedOutfit);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Modifier la tenue',
        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
      ),
      content: SingleChildScrollView(
        child: Column(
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
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              decoration: InputDecoration(
                labelText: 'Notes (optionnel)',
                hintText: 'Ex: Bon pour les soirées d\'été',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 3,
              style: GoogleFonts.poppins(),
            ),
          ],
        ),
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

