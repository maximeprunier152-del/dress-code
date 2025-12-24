import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/clothing_item.dart';
import '../../services/laundry_service.dart';
import '../../services/wardrobe_service.dart';

class LaundryPage extends StatefulWidget {
  const LaundryPage({super.key});

  @override
  State<LaundryPage> createState() => _LaundryPageState();
}

class _LaundryPageState extends State<LaundryPage> {
  List<ClothingItem> _dirtyItems = [];
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadDirtyItems();
    // Rafraîchir toutes les minutes pour mettre à jour les temps restants
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      LaundryService.checkAndUpdateAvailableItems();
      _loadDirtyItems();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _loadDirtyItems() {
    setState(() {
      _dirtyItems = LaundryService.getDirtyItems();
    });
  }

  void _markAsClean(ClothingItem item) {
    final cleanItem = LaundryService.markAsClean(item);
    WardrobeService.updateItem(cleanItem);
    _loadDirtyItems();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vêtement marqué comme propre !'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Lavage',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _dirtyItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.local_laundry_service,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aucun vêtement en lavage',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tous vos vêtements sont propres !',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                LaundryService.checkAndUpdateAvailableItems();
                _loadDirtyItems();
              },
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _dirtyItems.length,
                itemBuilder: (context, index) {
                  final item = _dirtyItems[index];
                  final timeRemaining = LaundryService.getTimeUntilAvailable(item);
                  final isAvailable = item.isAvailable;
                  
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey[200],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: item.imagePath.startsWith('assets/')
                              ? Image.asset(
                                  item.imagePath,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Icon(
                                      Icons.checkroom,
                                      color: Colors.grey[400],
                                    );
                                  },
                                )
                              : Image.network(
                                  item.imagePath,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Icon(
                                      Icons.checkroom,
                                      color: Colors.grey[400],
                                    );
                                  },
                                ),
                        ),
                      ),
                      title: Text(
                        item.name,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            item.category,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isAvailable
                                  ? Colors.green[50]
                                  : Colors.orange[50],
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isAvailable
                                      ? Icons.check_circle
                                      : Icons.access_time,
                                  size: 16,
                                  color: isAvailable
                                      ? Colors.green[700]
                                      : Colors.orange[700],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isAvailable
                                      ? 'Disponible'
                                      : LaundryService.formatTimeRemaining(timeRemaining),
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isAvailable
                                        ? Colors.green[700]
                                        : Colors.orange[700],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      trailing: isAvailable
                          ? IconButton(
                              icon: const Icon(Icons.check_circle, color: Colors.green),
                              onPressed: () => _markAsClean(item),
                              tooltip: 'Marquer comme propre',
                            )
                          : null,
                    ),
                  );
                },
              ),
            ),
    );
  }
}

