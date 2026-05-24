import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../main.dart'; // Import MainScaffold

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ScrollController _scrollController = ScrollController();
  List<String> _posterUrls = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkSession();
    _fetchPosters();
    _startAutoScroll();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkSession() async {
    final session = _supabase.auth.currentSession;
    if (session != null) {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainScaffold()),
        );
      }
    }
  }

  Future<void> _fetchPosters() async {
    try {
      final response = await _supabase
          .from('movies')
          .select('poster_path')
          .limit(20)
          .order('popularity', ascending: false);

      final List<String> posters = (response as List)
          .map((item) => item['poster_path'] as String?)
          .where((path) => path != null)
          .map((path) => 'https://image.tmdb.org/t/p/w500$path')
          .toList();

      if (mounted) {
        setState(() {
          _posterUrls = posters;
        });
      }
    } catch (e) {
      debugPrint('Error fetching posters: $e');
    }
  }

  void _startAutoScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(seconds: 60),
          curve: Curves.linear,
        );
      }
    });
  }

  Future<void> _googleSignIn() async {
    try {
      // 1. Google Cloud Console'dan aldığın "WEB CLIENT ID" buraya gelecek.
      // Neden Web ID? Çünkü Supabase token'ı doğrulamak için bunu ister.
      // (Mobil uygulamanın Client ID'si değil, Web Client ID'si!)
      const webClientId =
          '627522292482-njlj1k06b3119qea0gfmrkg061ld6v52.apps.googleusercontent.com';

      // 2. Mobilde (iOS/Android) Client ID'ler otomatik algılanır (json/plist dosyalarından).
      // Sadece 'serverClientId' parametresini vermemiz yeterli.
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: webClientId,
      );

      final googleUser = await googleSignIn.signIn();

      // Kullanıcı pencereyi kapatırsa işlem iptal
      if (googleUser == null) {
        return;
      }

      final googleAuth = await googleUser.authentication;
      final accessToken = googleAuth.accessToken;
      final idToken = googleAuth.idToken;

      if (accessToken == null) {
        throw 'No Access Token found.';
      }
      if (idToken == null) {
        throw 'No ID Token found.';
      }

      // 3. Supabase'e giriş yap
      await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainScaffold()),
        );
      }
    } catch (e) {
      print('Giriş Hatası Detayı: $e'); // Log'a yazdıralım
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Giriş Hatası: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1C),
      body: Stack(
        children: [
          // Animated Background
          if (_posterUrls.isNotEmpty)
            Opacity(
              opacity: 0.4,
              child: GridView.builder(
                controller: _scrollController,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 2 / 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                // Infinite scrolling effect by repeating the list
                itemCount: _posterUrls.length * 100,
                itemBuilder: (context, index) {
                  final url = _posterUrls[index % _posterUrls.length];
                  return Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Container(color: Colors.grey[900]),
                  );
                },
              ),
            ),

          // Gradient Overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF1C1C1C).withOpacity(0.6),
                  const Color(0xFF1C1C1C).withOpacity(0.9),
                  const Color(0xFF1C1C1C),
                ],
                stops: const [0.0, 0.6, 1.0],
              ),
            ),
          ),

          // Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  // Logo or App Name
                  Text(
                    'VibeMon',
                    style: GoogleFonts.poppins(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF00C896),
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Discover movies that match your vibe.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                  ),
                  const Spacer(),

                  // Google Sign-In Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _googleSignIn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 4,
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.black)
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const FaIcon(
                                  FontAwesomeIcons.google,
                                  color: Colors.red,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Continue with Google',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
