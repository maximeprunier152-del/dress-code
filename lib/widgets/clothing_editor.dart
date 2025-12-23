import 'package:flutter/material.dart';
import '../domain/clothing_item.dart';

class ClothingEditorSheet extends StatefulWidget {
  final ClothingItem initialItem;
  final Function(ClothingItem) onUpdate;

  const ClothingEditorSheet({
    super.key,
    required this.initialItem,
    required this.onUpdate,
  });

  @override
  State<ClothingEditorSheet> createState() => _ClothingEditorSheetState();
}

class _ClothingEditorSheetState extends State<ClothingEditorSheet> {
  late double _scale;
  late double _rotation;
  late double _dx;
  late double _dy;
  late double _tiltX;

  @override
  void initState() {
    super.initState();
    _scale = widget.initialItem.scale;
    _rotation = widget.initialItem.rotation;
    _dx = widget.initialItem.dx;
    _dy = widget.initialItem.dy;
    _tiltX = widget.initialItem.tiltX;
    // Appel initial pour mettre à jour l'affichage
    _updateItem();
  }

  void _updateItem() {
    widget.onUpdate(
      widget.initialItem.copyWith(
        scale: _scale,
        rotation: _rotation,
        dx: _dx,
        dy: _dy,
        tiltX: _tiltX,
      ),
    );
  }

  void _reset() {
    setState(() {
      _scale = 1.0;
      _rotation = 0.0;
      _dx = 0.0;
      _dy = 0.0;
      _tiltX = 0.0;
    });
    _updateItem();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ajuster le vêtement',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                // Slider Zoom
                _buildSlider(
                  label: 'Zoom',
                  value: _scale,
                  min: 0.5,
                  max: 2.5,
                  onChanged: (value) {
                    setState(() {
                      _scale = value;
                    });
                    _updateItem();
                  },
                ),
                const SizedBox(height: 20),
                // Slider Rotation
                _buildSlider(
                  label: 'Rotation',
                  value: _rotation,
                  min: -3.14,
                  max: 3.14,
                  onChanged: (value) {
                    setState(() {
                      _rotation = value;
                    });
                    _updateItem();
                  },
                  formatValue: (value) => '${(value * 180 / 3.14159).toStringAsFixed(1)}°',
                ),
                const SizedBox(height: 20),
                // Slider Position X
                _buildSlider(
                  label: 'Position X',
                  value: _dx,
                  min: -100,
                  max: 100,
                  onChanged: (value) {
                    setState(() {
                      _dx = value;
                    });
                    _updateItem();
                  },
                  formatValue: (value) => value.toStringAsFixed(1),
                ),
                const SizedBox(height: 20),
                // Slider Position Y
                _buildSlider(
                  label: 'Position Y',
                  value: _dy,
                  min: -100,
                  max: 100,
                  onChanged: (value) {
                    setState(() {
                      _dy = value;
                    });
                    _updateItem();
                  },
                  formatValue: (value) => value.toStringAsFixed(1),
                ),
                const SizedBox(height: 20),
                // Slider Perspective (Tilt)
                _buildSlider(
                  label: 'Perspective (Tilt)',
                  value: _tiltX,
                  min: -0.5,
                  max: 0.5,
                  onChanged: (value) {
                    setState(() {
                      _tiltX = value;
                    });
                    _updateItem();
                  },
                  formatValue: (value) => value.toStringAsFixed(2),
                ),
                const SizedBox(height: 24),
                // Boutons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _reset,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text('Réinitialiser'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text('Valider'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    String Function(double)? formatValue,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              formatValue?.call(value) ?? value.toStringAsFixed(2),
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          onChanged: onChanged,
          activeColor: Colors.deepPurple,
        ),
      ],
    );
  }
}

