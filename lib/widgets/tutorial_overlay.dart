import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Widget overlay pour le système de tutoriel avec highlighter
class TutorialOverlay extends StatelessWidget {
  final Widget child;
  final GlobalKey? targetKey;
  final String title;
  final String description;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;
  final VoidCallback? onPause;
  final VoidCallback? onSkip;
  final bool showControls;
  final double progress;

  const TutorialOverlay({
    super.key,
    required this.child,
    this.targetKey,
    required this.title,
    required this.description,
    this.onNext,
    this.onPrevious,
    this.onPause,
    this.onSkip,
    this.showControls = true,
    this.progress = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Contenu principal
        child,
        // Overlay du tutoriel
        if (targetKey != null)
          _TutorialHighlight(
            targetKey: targetKey!,
            title: title,
            description: description,
            onNext: onNext,
            onPrevious: onPrevious,
            onPause: onPause,
            onSkip: onSkip,
            showControls: showControls,
            progress: progress,
          ),
      ],
    );
  }
}

class _TutorialHighlight extends StatefulWidget {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;
  final VoidCallback? onPause;
  final VoidCallback? onSkip;
  final bool showControls;
  final double progress;

  const _TutorialHighlight({
    required this.targetKey,
    required this.title,
    required this.description,
    this.onNext,
    this.onPrevious,
    this.onPause,
    this.onSkip,
    this.showControls = true,
    this.progress = 0.0,
  });

  @override
  State<_TutorialHighlight> createState() => _TutorialHighlightState();
}

class _TutorialHighlightState extends State<_TutorialHighlight> {
  Rect? _targetRect;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateTargetPosition();
    });
  }

  void _updateTargetPosition() {
    final RenderBox? renderBox =
        widget.targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && mounted) {
      final offset = renderBox.localToGlobal(Offset.zero);
      final size = renderBox.size;
      setState(() {
        _targetRect = Rect.fromLTWH(
          offset.dx,
          offset.dy,
          size.width,
          size.height,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    if (_targetRect == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateTargetPosition();
      });
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: () {
        // Empêcher les interactions avec le contenu en arrière-plan
      },
      child: CustomPaint(
        painter: _HighlightPainter(
          targetRect: _targetRect!,
          screenSize: size,
        ),
        child: Stack(
          children: [
            // Contenu du tutoriel
            Positioned(
              left: _targetRect!.left,
              top: _targetRect!.bottom + 16,
              right: size.width - _targetRect!.right,
              child: _buildTutorialCard(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTutorialCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barre de progression
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: widget.progress / 100,
                  backgroundColor: Colors.grey[200],
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF6C63FF),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${widget.progress.toInt()}%',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Titre
          Text(
            widget.title,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 8),
          // Description
          Text(
            widget.description,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
          if (widget.showControls) ...[
            const SizedBox(height: 20),
            // Boutons de contrôle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Bouton Précédent
                if (widget.onPrevious != null)
                  TextButton.icon(
                    onPressed: widget.onPrevious,
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: Text(
                      'Précédent',
                      style: GoogleFonts.poppins(fontSize: 14),
                    ),
                  )
                else
                  const SizedBox.shrink(),
                // Boutons Pause et Passer
                Row(
                  children: [
                    if (widget.onPause != null)
                      TextButton.icon(
                        onPressed: widget.onPause,
                        icon: const Icon(Icons.pause, size: 18),
                        label: Text(
                          'Pause',
                          style: GoogleFonts.poppins(fontSize: 14),
                        ),
                      ),
                    if (widget.onSkip != null) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: widget.onSkip,
                        child: Text(
                          'Passer tout',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                // Bouton Suivant
                if (widget.onNext != null)
                  ElevatedButton.icon(
                    onPressed: widget.onNext,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: Text(
                      'Suivant',
                      style: GoogleFonts.poppins(fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                    ),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HighlightPainter extends CustomPainter {
  final Rect targetRect;
  final Size screenSize;

  _HighlightPainter({
    required this.targetRect,
    required this.screenSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.7)
      ..blendMode = BlendMode.srcOver;

    // Dessiner un rectangle qui couvre tout l'écran
    canvas.drawRect(Rect.fromLTWH(0, 0, screenSize.width, screenSize.height), paint);

    // Créer un chemin qui exclut la zone cible
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, screenSize.width, screenSize.height));
    
    // Soustraire la zone cible avec un padding
    const padding = 8.0;
    final highlightRect = Rect.fromLTRB(
      targetRect.left - padding,
      targetRect.top - padding,
      targetRect.right + padding,
      targetRect.bottom + padding,
    );
    
    path.addRRect(
      RRect.fromRectAndRadius(highlightRect, const Radius.circular(12)),
    );

    // Utiliser BlendMode pour créer l'effet de "trou"
    final highlightPaint = Paint()
      ..color = Colors.transparent
      ..blendMode = BlendMode.clear;

    canvas.drawPath(path, highlightPaint);

    // Dessiner un contour autour de la zone cible
    final borderPaint = Paint()
      ..color = const Color(0xFF6C63FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    canvas.drawRRect(
      RRect.fromRectAndRadius(highlightRect, const Radius.circular(12)),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

