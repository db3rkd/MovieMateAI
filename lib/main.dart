import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:vibemon/l10n/app_localizations.dart';
import 'package:vibemon/services/notification_service.dart';

// Localization Imports
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:vibemon/l10n/app_localizations.dart';
import 'package:vibemon/services/language_service.dart';

import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'screens/explore_mood_screen.dart';
import 'screens/vibe_search_page.dart';
import 'screens/login_screen.dart';
import 'screens/my_library_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart'; // New Import

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  await dotenv.load(fileName: ".env");

  // WARNING: Temporarily using Service Role Key from .env.
  // In production, use the Anon Key and enable RLS.
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  await NotificationService().init();
  await LanguageService.instance.loadSavedLanguage();
  runApp(const VibeMonApp());
}

class VibeMonApp extends StatelessWidget {
  const VibeMonApp({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, child) {
        return MaterialApp(
          title: 'VibeMon',
          debugShowCheckedModeBanner: false,
          locale: LanguageService.instance.locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en'),
            Locale('tr'),
            Locale('ko'),
            Locale('ja'),
            Locale('pt'),
            Locale('zh'),
            Locale('es'),
            Locale('fr'),
            Locale('it'),
            Locale('de'),
            Locale('hi'),
          ],
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(
              0xFF050505,
            ), // Deep Black for contrast
            primaryColor: const Color(0xFF00FFC2), // Neon Teal
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00FFC2),
              secondary: Color(0xFFBC13FE), // Electric Purple
              surface: Color(0xFF121212),
            ),
            textTheme: GoogleFonts.poppinsTextTheme(
              Theme.of(context).textTheme,
            ).apply(bodyColor: Colors.white, displayColor: Colors.white),
            useMaterial3: true,
          ),
          home: session != null ? const MainScaffold() : const LoginScreen(),
        );
      },
    );
  }
}

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomeScreen(),
    const ExploreMoodScreen(),
    const VibeSearchPage(),
    const MyLibraryScreen(),
    const SettingsScreen(), // New Page
  ];

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // Important for floating navbar
      body: Stack(
        children: [
          // Main Content
          IndexedStack(index: _currentIndex, children: _pages),
          // Floating Glass Navigation Bar
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: CustomNavBar(
              currentIndex: _currentIndex,
              onTap: _onItemTapped,
            ),
          ),
        ],
      ),
    );
  }
}

class CustomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: 70,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(26), // 0.1 * 255
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Colors.white.withAlpha(51), // 0.2 * 255
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(Icons.home_rounded, 0),
              _buildNavItem(Icons.explore_rounded, 1), // Explore Mood
              _buildNavItem(Icons.search_rounded, 2), // Vibe Search
              _buildNavItem(Icons.video_library_rounded, 3), // Library
              _buildNavItem(Icons.settings_rounded, 4), // Settings
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, int index) {
    final isSelected = currentIndex == index;
    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF00C896).withAlpha(51)
              : Colors.transparent, // 0.2 * 255
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isSelected
              ? const Color(0xFF00C896)
              : Colors.white.withAlpha(153), // 0.6 * 255
          size: 28,
        ),
      ),
    );
  }
}
