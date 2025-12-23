import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Bandeau discret pour reprendre le tutoriel
class TutorialBanner extends StatelessWidget {
  final double progress;
  final VoidCallback onResume;

  const TutorialBanner({
    super.key,
    required this.progress,
    required this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFF6C63FF).withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.school,
            color: const Color(0xFF6C63FF),
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tutoriel en cours (${progress.toInt()}%)',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1F2937),
              ),
            ),
          ),
          TextButton(
            onPressed: onResume,
            child: Text(
              'Reprendre',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF6C63FF),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

