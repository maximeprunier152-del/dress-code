import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode, debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/user_preferences.dart';
import 'services/user_service.dart';
import 'presentation/pages/auth_page.dart';
import 'presentation/pages/setup_profile_page.dart';
import 'presentation/pages/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Debug: Lister tous les assets détectés par Flutter
  if (kDebugMode) {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final assets = manifest.listAssets();
      debugPrint('📦 ASSETS DÉTECTÉS (${assets.length} fichiers):');
      for (final asset in assets) {
        debugPrint('   - $asset');
      }
      // Vérifier spécifiquement le defaultTshirt
      if (assets.contains('assets/images/tshirt_base.png')) {
        debugPrint('✅ defaultTshirt trouvé: assets/images/tshirt_base.png');
      } else {
        debugPrint('❌ defaultTshirt NON TROUVÉ: assets/images/tshirt_base.png');
      }
    } catch (e) {
      debugPrint('⚠️ Erreur lors du chargement du manifest: $e');
    }
  }

  // Initialisation Firebase avec timeout pour éviter les blocages
  try {
    await Future.wait([
      if (kIsWeb)
        Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: "AIzaSyCN0z3qX2uACBCjmASkEsSJW43aSelSl3I",
            authDomain: "dress-code-53ecc.firebaseapp.com",
            projectId: "dress-code-53ecc",
            storageBucket: "dress-code-53ecc.firebasestorage.app",
            messagingSenderId: "290789060104",
            appId: "1:290789060104:web:6906c440fa80ba4503abbd",
            measurementId: "G-ZCETSTN677",
          ),
        )
      else
        Firebase.initializeApp(),
    ]).timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        // Si Firebase prend trop de temps, continuer quand même
        throw TimeoutException('Firebase initialization timeout');
      },
    );
  } catch (e) {
    // En cas d'erreur, continuer quand même pour ne pas bloquer l'app
    debugPrint('Firebase initialization error: $e');
  }

  runApp(const DressCodeApp());
}

class DressCodeApp extends StatelessWidget {
  const DressCodeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dress Code',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.light,
        ),
        primaryColor: const Color(0xFF6C63FF),
        scaffoldBackgroundColor: const Color(0xFFF9FAFB),
        fontFamily: GoogleFonts.poppins().fontFamily,
        textTheme: GoogleFonts.poppinsTextTheme(),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: Color(0xFF1F2937)),
          titleTextStyle: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F2937),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6C63FF),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      routes: {
        '/auth': (context) => const AuthPage(),
        '/setup': (context) => const SetupProfilePage(),
        '/home': (context) => FutureBuilder<Map<String, dynamic>>(
          future: _loadUserData(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }
            
            final userData = userSnapshot.data ?? {};
            return HomePage(
              pseudo: userData['pseudo'] as String?,
              height: userData['height'] as double?,
              weight: userData['weight'] as double?,
            );
          },
        ),
      },
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          final user = snapshot.data;

          if (user == null) {
            // Pas d'utilisateur connecté, afficher AuthPage
            return const AuthPage();
          }

          // Utilisateur connecté, vérifier si le profil est complet
          return FutureBuilder<bool>(
            future: UserService.hasCompleteProfile(user.uid),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final hasCompleteProfile = profileSnapshot.data ?? false;

              if (!hasCompleteProfile) {
                // Profil incomplet, rediriger vers SetupProfilePage
                return const SetupProfilePage();
              }

              // Profil complet, charger les données et afficher HomePage
              return FutureBuilder<Map<String, dynamic>>(
                future: _loadUserData(),
                builder: (context, userSnapshot) {
                  if (userSnapshot.connectionState == ConnectionState.waiting) {
                    return const Scaffold(
                      body: Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  
                  final userData = userSnapshot.data ?? {};
                  return HomePage(
                    pseudo: userData['pseudo'] as String?,
                    height: userData['height'] as double?,
                    weight: userData['weight'] as double?,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<Map<String, dynamic>> _loadUserData() async {
    final pseudo = await UserPreferences.getPseudo();
    final height = await UserPreferences.getHeight();
    final weight = await UserPreferences.getWeight();
    
    return {
      'pseudo': pseudo,
      'height': height,
      'weight': weight,
    };
  }
}