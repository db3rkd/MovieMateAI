import 'dart:async';
import 'dart:ui'; // For Glassmorphism ImageFilter
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/ai_service.dart';
import 'movie_detail_screen.dart';
import '../widgets/smart_network_image.dart';

import '../services/supabase_service.dart'; // NEW IMPORT
import '../utils/connection_helper.dart';
import 'package:vibemon/l10n/app_localizations.dart';

class VibeSearchPage extends StatefulWidget {
  const VibeSearchPage({super.key});

  @override
  State<VibeSearchPage> createState() => _VibeSearchPageState();
}

class _VibeSearchPageState extends State<VibeSearchPage>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _controller = TextEditingController();
  final AIService _aiService = AIService();

  List<Map<String, dynamic>> _results = [];
  bool _isLoading = false;
  bool? _lastSearchWasMovie;

  Future<void> _search({required bool isMovie}) async {
    final query = _controller.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a vibe description!")),
      );
      return;
    }

    // Check Internet
    final hasConnection = await hasInternetConnection();
    if (!hasConnection) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "⚠️ No Internet Connection. Please check your settings.",
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    // Log Analytics (Existing)
    // await AnalyticsService.logAction('vibe_search', details: query);

    // NEW: Log via SupabaseService
    final actionType = isMovie ? 'vibe_search_movie' : 'vibe_search_tv';
    final detailsString = 'Prompt: $query';

    setState(() {
      _isLoading = true;
      _results = [];
      _lastSearchWasMovie = isMovie;
    });

    try {
      final results = await _aiService.searchByVibe(query, isMovie: isMovie);

      // Log Success
      SupabaseService().logAction(
        actionType: actionType,
        details: detailsString,
        isSuccess: true,
      );

      setState(() {
        _results = results;
      });
    } catch (e) {
      // Log Error
      SupabaseService().logAction(
        actionType: actionType,
        details: '$detailsString | Error: $e',
        isSuccess: false,
      );

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Map<String, String> get _vibeMoods {
    final loc = AppLocalizations.of(context)!;
    return {
      loc.vibeFeelGood: loc.vibeFeelGoodDesc,
      loc.vibeDarkMystery: loc.vibeDarkMysteryDesc,
      loc.vibeSciFi: loc.vibeSciFiDesc,
      loc.vibeTearjerker: loc.vibeTearjerkerDesc,
      loc.vibeMindBending: loc.vibeMindBendingDesc,
      loc.vibeGothic: loc.vibeGothicDesc,
    };
  }

  // Animation State
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;
  String _hintText = "";
  int _promptIndex = 0;
  int _charIndex = 0;
  bool _isDeleting = false;
  Timer? _typewriterTimer;

  List<String> get _prompts {
    final loc = AppLocalizations.of(context)!;
    return [
      loc.promptCyberpunk,
      loc.promptSadRomance,
      loc.prompt80sHorror,
      loc.promptTimeTravel,
      loc.promptRainyDay,
      loc.promptUnderdog,
      loc.promptDarkFantasy,
      loc.promptPsychoMystery,
      loc.promptSpaceOpera,
      loc.promptIndieDrama,
    ];
  }

  @override
  void initState() {
    super.initState();
    _startTypewriterAnimation();
    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _typewriterTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startTypewriterAnimation() {
    _typewriterTimer?.cancel();

    _typewriterTimer = Timer(
      Duration(
        milliseconds: _isDeleting ? 30 : 50, // 30ms delete, 50ms type
      ),
      () {
        if (!mounted) return;

        setState(() {
          if (_isDeleting) {
            // DELETING LOGIC
            if (_charIndex > 0) {
              _charIndex--;
              _hintText = _prompts[_promptIndex].substring(0, _charIndex);
              _startTypewriterAnimation(); // Continue deleting
            } else {
              // Finished deleting, move to next prompt
              _isDeleting = false;
              _promptIndex = (_promptIndex + 1) % _prompts.length;
              // Small pause before typing next prompt
              _typewriterTimer = Timer(
                const Duration(milliseconds: 200),
                _startTypewriterAnimation,
              );
            }
          } else {
            // TYPING LOGIC
            if (_charIndex < _prompts[_promptIndex].length) {
              _charIndex++;
              _hintText = _prompts[_promptIndex].substring(0, _charIndex);
              _startTypewriterAnimation(); // Continue typing
            } else {
              // Finished typing, Pause for read
              _isDeleting = true;
              _typewriterTimer = Timer(
                const Duration(milliseconds: 1500),
                _startTypewriterAnimation,
              );
            }
          }
        });
      },
    );
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                AppLocalizations.of(context)!.vibeSearch,
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)!.describeMood,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 24),

              // Glowing AI Input
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _isFocused
                        ? const Color(0xFF00FFC2)
                        : Colors.white.withOpacity(0.1),
                  ),
                  boxShadow: _isFocused
                      ? [
                          BoxShadow(
                            color: const Color(0xFF00FFC2).withOpacity(0.3),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ]
                      : [],
                ),
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      Icons.auto_awesome,
                      color: _isFocused ? const Color(0xFF00FFC2) : Colors.grey,
                    ),
                    hintText: _hintText,
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(20),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Suggestion Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _vibeMoods.entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ActionChip(
                        label: Text(
                          entry.key,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: Colors.white.withOpacity(0.05),
                        side: BorderSide(
                          color: const Color(0xFF00FFC2).withOpacity(0.3),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        onPressed: () {
                          setState(() {
                            _controller.text = entry.value;
                          });
                          // Optionally auto-search immediately
                          _search(isMovie: true); // Default to movies
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: _buildSearchButton(
                      label: AppLocalizations.of(context)!.searchMovies,
                      icon: Icons.movie_outlined,
                      onTap: () => _search(isMovie: true),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildSearchButton(
                      label: AppLocalizations.of(context)!.searchTv,
                      icon: Icons.tv,
                      onTap: () => _search(isMovie: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Results Section
              if (_isLoading)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFF00FFC2)),
                  ),
                )
              else if (_results.isEmpty && _lastSearchWasMovie != null)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.white.withOpacity(0.2),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No results found matching your vibe.',
                          style: GoogleFonts.poppins(
                            color: Colors.white.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (context, index) {
                      final item = _results[index];
                      // Note: Adjust these keys based on your actual Supabase response structure
                      // Assuming 'title', 'poster_path' (or 'poster_url'), 'overview', 'similarity'
                      final title =
                          item['title'] ?? item['name'] ?? 'Unknown Title';
                      final overview =
                          item['overview'] ?? 'No overview available.';
                      final posterPath =
                          item['poster_path'] ?? item['poster_url'];
                      final similarity = (item['similarity'] ?? 0.0) * 100;

                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MovieDetailScreen(
                                movieData: item,
                                isMovie: _lastSearchWasMovie ?? true,
                                heroTag: 'vibe-search-${item['id']}',
                              ),
                            ),
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              margin: EdgeInsets
                                  .zero, // Margin handled by parent padding or spacing if needed, but here we keep it outside or adjust
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.03),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.08),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Poster
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Stack(
                                      children: [
                                        Hero(
                                          tag: 'vibe-search-${item['id']}',
                                          child: SmartNetworkImage(
                                            imagePath: posterPath,
                                            isMovie:
                                                _lastSearchWasMovie ?? true,
                                            isPoster: true,
                                            width: 80,
                                            height: 120,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        Positioned(
                                          top: 4,
                                          right: 4,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withOpacity(
                                                0.7,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.star,
                                                  color: Colors.amber,
                                                  size: 10,
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  (item['vote_average'] ?? 0.0)
                                                      .toStringAsFixed(1),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),

                                  // Content
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                title,
                                                style: GoogleFonts.poppins(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                  color: Colors.white,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFF00FFC2,
                                                ).withOpacity(0.2),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '%${similarity.toStringAsFixed(0)} Match',
                                                style: const TextStyle(
                                                  color: Color(0xFF00FFC2),
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          overview,
                                          style: GoogleFonts.poppins(
                                            color: Colors.white.withOpacity(
                                              0.7,
                                            ),
                                            fontSize: 12,
                                          ),
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF00FFC2).withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF00FFC2).withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF00FFC2), size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  color: const Color(0xFF00FFC2),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
