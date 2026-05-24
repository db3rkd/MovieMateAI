import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import '../services/ai_service.dart';
import 'find_similar_screen.dart';
import '../utils/connection_helper.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart'; // NEW IMPORT
import '../widgets/smart_network_image.dart'; // NEW IMPORT
import '../models/movie.dart'; // Import Movie Model

class MovieDetailScreen extends StatefulWidget {
  final Map<String, dynamic> movieData;
  final bool isMovie;
  final String? heroTag;

  const MovieDetailScreen({
    super.key,
    required this.movieData,
    this.isMovie = true,
    this.heroTag,
  });

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  bool isSaved = false;
  bool isWatched = false; // New State
  final AIService _aiService = AIService();
  final SupabaseService _supabaseService = SupabaseService(); // New Service
  bool _isLoadingSimilar = false;
  final SupabaseClient _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _checkIfSaved();
    _checkIfSaved();
  }

  Future<void> _checkIfSaved() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final movieId = widget.movieData['id'];
    if (movieId == null) return;

    final mediaType = widget.isMovie ? 'movie' : 'tv';

    // Call Supabase to check status
    final status = await _supabaseService.checkStatus(
      userId: user.id,
      movieId: movieId,
      mediaType: mediaType,
    );

    if (mounted) {
      setState(() {
        // isSaved (Watchlist) is true ONLY if it exists in DB AND is_watched is false.
        final bool inDb = status['isSaved']!;
        final bool watched = status['isWatched']!;

        isSaved = inDb && !watched;
        isWatched = watched;
      });
    }
  }

  Future<void> _toggleSave() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please sign in to save movies.")),
      );
      return;
    }

    final movieId = widget.movieData['id'];
    if (movieId == null) return;

    // Optimistic Update
    setState(() {
      isSaved = !isSaved;
    });

    try {
      final mediaType = widget.isMovie ? 'movie' : 'tv';
      // If we just optimized to true, we want to SAVE (shouldSave: true).
      // If we just optimized to false, we want to REMOVE (shouldSave: false).
      final shouldSave = isSaved;

      // Create Movie Object to pass
      final movie = Movie.fromJson({
        ...widget.movieData,
        'media_type': mediaType,
      });

      await _supabaseService.toggleSave(
        movie: movie,
        mediaType: mediaType,
        shouldSave: shouldSave,
      );

      if (mounted) {
        if (isSaved) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Added to Watchlist"),
              duration: Duration(seconds: 1),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Removed from Watchlist"),
              duration: Duration(seconds: 1),
            ),
          );
        }
      }
    } catch (e) {
      // Revert state on error
      if (mounted) {
        setState(() {
          isSaved = !isSaved;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error updating library: $e")));
      }
    }
  }

  Future<void> _toggleWatched() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final movieId = widget.movieData['id'];
    if (movieId == null) return;

    setState(() {
      isWatched = !isWatched;
      // If marked as watched, it's no longer in "Watchlist" (To Watch)
      if (isWatched) {
        isSaved = false;
      }
      // If un-watched, do we add back to watchlist?
      // Usually marking as un-watched might mean "I haven't watched it",
      // but doesn't auto-add to watchlist unless user asks.
      // We'll leave isSaved as false unless user clicks bookmark.
    });

    try {
      final mediaType = widget.isMovie ? 'movie' : 'tv';
      await _supabaseService.setWatched(
        userId: user.id,
        movieId: movieId,
        mediaType: mediaType,
        isWatched: isWatched,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isWatched ? "Marked as Watched" : "Removed from Watched",
            ),
            duration: const Duration(seconds: 1),
            backgroundColor: isWatched ? const Color(0xFF00C896) : Colors.grey,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        // Revert
        setState(() {
          isWatched = !isWatched;
          // Revert isSaved logic if needed?
          // Logic is complex to revert strictly without knowing previous state,
          // but usually error is rare. We'll strict revert isWatched.
          // If we want to be perfect, we should store values before setState.
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  // _logView method removed as per analytics refinement requirements

  Future<void> _findSimilar() async {
    final id = widget.movieData['id'];
    if (id == null) return;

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

    setState(() {
      _isLoadingSimilar = true;
    });

    // Logging details
    final title =
        widget.movieData['title'] ?? widget.movieData['name'] ?? 'Unknown';
    final detailsString = 'Source: $title (ID: $id)';

    try {
      List<Map<String, dynamic>> results;
      if (widget.isMovie) {
        results = await _aiService.getSimilarMoviesById(id);
      } else {
        results = await _aiService.getSimilarTVShowsById(id);
      }

      // Log Success
      _supabaseService.logAction(
        actionType: 'find_similar',
        details: detailsString,
        isSuccess: true,
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FindSimilarScreen(
              items: results,
              isMovie: widget.isMovie,
              sourceDirector: widget.movieData['director'],
            ),
          ),
        );
      }
    } catch (e) {
      // Log Error
      _supabaseService.logAction(
        actionType: 'find_similar',
        details: '$detailsString | Error: $e',
        isSuccess: false,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error finding similar items: $e")),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingSimilar = false;
        });
      }
    }
  }

  // Helper for Metadata Box - Modernized
  Widget _buildInfoBox(String label, String value, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.white70, size: 12),
                const SizedBox(width: 4),
              ],
              Text(
                label.toUpperCase(),
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Data extraction with fallbacks
    final title =
        widget.movieData['title'] ??
        widget.movieData['name'] ??
        'Unknown Title';
    final posterPath =
        widget.movieData['poster_path'] ?? widget.movieData['poster_url'];
    // Removed old imageUrl logic since SmartNetworkImage handles it with path

    // Backdrop extraction
    final backdropPath = widget.movieData['backdrop_path'];

    final score =
        widget.movieData['vote_average'] ?? widget.movieData['score'] ?? 0.0;
    final overview = widget.movieData['overview'] ?? "No overview available.";
    final releaseDate =
        widget.movieData['release_date'] ??
        widget.movieData['first_air_date'] ??
        'Unknown Date';

    // Extract year from date string (YYYY-MM-DD)
    final year = releaseDate.length >= 4
        ? releaseDate.substring(0, 4)
        : releaseDate;

    // Data Preparation
    final List<Widget> metaWidgets = [];

    // 1. Type
    metaWidgets.add(
      _buildInfoBox(
        "TYPE",
        widget.isMovie ? "Movie" : "TV Series",
        icon: widget.isMovie ? Icons.movie_outlined : Icons.tv,
      ),
    );

    // 2. Year
    if (year != "Unknown Date") {
      metaWidgets.add(_buildInfoBox("YEAR", year, icon: Icons.calendar_today));
    }

    // 3. Language
    final lang = widget.movieData['original_language']
        ?.toString()
        .toUpperCase();
    if (lang != null) {
      metaWidgets.add(_buildInfoBox("LANGUAGE", lang, icon: Icons.language));
    }

    if (widget.isMovie) {
      // Movie Specific
      // Runtime
      final runtime = widget.movieData['runtime'];
      if (runtime != null && runtime is int) {
        final hours = runtime ~/ 60;
        final minutes = runtime % 60;
        metaWidgets.add(
          _buildInfoBox(
            "RUNTIME",
            "${hours}h ${minutes}m",
            icon: Icons.access_time,
          ),
        );
      }

      // Director
      final director = widget.movieData['director'];
      if (director != null) {
        metaWidgets.add(
          _buildInfoBox("DIRECTOR", director.toString(), icon: Icons.person),
        );
      }
    } else {
      // TV Specific
      final seasons = widget.movieData['number_of_seasons'];
      if (seasons != null) {
        metaWidgets.add(
          _buildInfoBox("SEASONS", seasons.toString(), icon: Icons.layers),
        );
      }

      final episodes = widget.movieData['number_of_episodes'];
      if (episodes != null) {
        metaWidgets.add(
          _buildInfoBox("EPISODES", episodes.toString(), icon: Icons.list),
        );
      }

      // Duration
      final runTimeList = widget.movieData['episode_run_time'];
      if (runTimeList != null &&
          runTimeList is List &&
          runTimeList.isNotEmpty) {
        final firstRunTime = runTimeList.first;
        metaWidgets.add(
          _buildInfoBox("DURATION", "${firstRunTime}m", icon: Icons.timer),
        );
      }
    }

    // Genres removed from here as they are now displayed in a dedicated section below.

    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1C),
      // 3. Floating Action Button
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoadingSimilar ? null : _findSimilar,
        backgroundColor: const Color(0xFF00C896),
        icon: _isLoadingSimilar
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.auto_awesome, color: Colors.white),
        label: Text(
          "Find Similar",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // 1. Cinematic Hero Header
          SliverAppBar(
            expandedHeight: 400.0,
            pinned: true,
            backgroundColor: const Color(0xFF1C1C1C),
            leading: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            actions: [
              // Watched Toggle
              Container(
                margin: const EdgeInsets.only(top: 8, bottom: 8, right: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(
                    isWatched
                        ? Icons.visibility
                        : Icons.visibility_off_outlined,
                    color: isWatched ? const Color(0xFF00C896) : Colors.white,
                    size: 24,
                  ),
                  onPressed: _toggleWatched,
                ),
              ),
              // Save Toggle
              Container(
                margin: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(
                    isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: isSaved ? const Color(0xFF00C896) : Colors.white,
                    size: 24,
                  ),
                  onPressed: _toggleSave,
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Background: Backdrop Image
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 300,
                    child: SmartNetworkImage(
                      imagePath: backdropPath,
                      secondaryImagePath:
                          posterPath, // Fallback to poster if backdrop missing
                      isMovie: widget.isMovie,
                      isPoster: false,
                      width: double.infinity,
                      height: 300,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                  // Gradient Overlay
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 301,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            const Color(0xFF1C1C1C).withOpacity(0.1),
                            const Color(0xFF1C1C1C),
                          ],
                          stops: const [0.0, 0.6, 1.0],
                        ),
                      ),
                    ),
                  ),
                  // Poster: Positioned
                  Positioned(
                    left: 24,
                    bottom: 40,
                    child: Hero(
                      tag: widget.heroTag ?? 'poster-${widget.movieData['id']}',
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.5),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            // Sized box to constrain the SmartNetworkImage
                            width: 120,
                            height: 180,
                            child: SmartNetworkImage(
                              imagePath: posterPath,
                              isMovie: widget.isMovie,
                              isPoster: true,
                              width: 120,
                              height: 180,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Rating Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Colors.amber,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          score.toStringAsFixed(1),
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 2. Modern Meta Data Chips
                  Wrap(spacing: 12, runSpacing: 12, children: metaWidgets),

                  const SizedBox(height: 24),

                  // Genres Display
                  Builder(
                    builder: (context) {
                      String? genresStr;
                      final rawGenres = widget.movieData['genres'];
                      if (rawGenres is String) {
                        genresStr = rawGenres;
                      } else if (rawGenres is List) {
                        if (rawGenres.isNotEmpty && rawGenres.first is Map) {
                          genresStr = rawGenres
                              .map((g) => g['name'].toString())
                              .join(', ');
                        } else {
                          genresStr = rawGenres.join(', ');
                        }
                      }

                      if (genresStr == null || genresStr.isEmpty) {
                        return const SizedBox.shrink();
                      }

                      final genreList = genresStr
                          .split(',')
                          .map((e) => e.trim())
                          .toList();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Genres",
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: genreList.map((genre) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: Text(
                                  genre,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12, // Reduced font size slightly
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),
                        ],
                      );
                    },
                  ),

                  // Overview
                  Text(
                    'Overview',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    overview,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      color: Colors.white70,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 100), // Bottom padding for FAB
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
