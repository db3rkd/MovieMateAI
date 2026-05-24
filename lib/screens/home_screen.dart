import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'movie_detail_screen.dart';
import 'dart:ui';
import '../widgets/smart_network_image.dart';

import 'package:vibemon/l10n/app_localizations.dart';
import 'upcoming_releases_screen.dart'; // NEW IMPORT

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseClient _supabase = Supabase.instance.client;
  late AnimationController _iconAnimationController;
  late Animation<Color?> _iconColorAnimation;

  @override
  void initState() {
    super.initState();
    _iconAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _iconColorAnimation = ColorTween(
      begin: const Color(0xFF00FFC2), // Neon Teal
      end: const Color(0xFFBD00FF), // Neon Purple
    ).animate(_iconAnimationController);
  }

  @override
  void dispose() {
    _iconAnimationController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetchData(
    String table, {
    bool isTv = false,
  }) async {
    try {
      // Join with main tables to ensure we have vote_average
      final String selectQuery = isTv
          ? '*, tv_shows(vote_average)'
          : '*, movies(vote_average)';
      final response = await _supabase
          .from(table)
          .select(selectQuery)
          .limit(20);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching $table with join: $e');
      // Fallback to simple select if join fails (e.g. if table is a view or already has data)
      try {
        final response = await _supabase.from(table).select().limit(20);
        return List<Map<String, dynamic>>.from(response);
      } catch (e2) {
        debugPrint('Error fetching $table fallback: $e2');
        return [];
      }
    }
  }

  void _openSearch() {
    showSearch(
      context: context,
      delegate: MovieSearchDelegate(supabase: _supabase),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black.withOpacity(0.5),
        elevation: 0,
        title: Text(
          'VibeMon',
          style: GoogleFonts.bebasNeue(
            color: const Color(0xFF00C896), // Netflix Green
            fontSize: 30,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          AnimatedBuilder(
            animation: _iconColorAnimation,
            builder: (context, child) {
              return Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _iconColorAnimation.value!.withOpacity(0.15),
                  border: Border.all(
                    color: _iconColorAnimation.value!.withOpacity(0.6),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _iconColorAnimation.value!.withOpacity(0.5),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.calendar_month_outlined,
                    color: Colors.white,
                    size: 28,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const UpcomingReleasesScreen(),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white, size: 28),
            onPressed: _openSearch,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 100), // Space for nav bar
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top spacing for transparent AppBar
            const SizedBox(height: 100),

            _buildSection(
              "🔥 ${AppLocalizations.of(context)!.movies}",
              "trend_movies",
            ),
            _buildSection(
              "📺 ${AppLocalizations.of(context)!.tvSeries}",
              "trend_tv_shows",
              isTv: true,
            ),
            _buildSection(
              "🍿 ${AppLocalizations.of(context)!.movies} (${AppLocalizations.of(context)!.all})",
              "new_movies",
            ),
            _buildSection(
              "🌟 ${AppLocalizations.of(context)!.tvSeries} (${AppLocalizations.of(context)!.all})",
              "new_tv_shows",
              isTv: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String tableName, {bool isTv = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Text(
            title,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(
          height: 200, // Height for vertical posters
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _fetchData(tableName, isTv: isTv),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFF00C896)),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                );
              }
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                // Fallback Mock Data if table is empty (for demo purposes)
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: 5,
                  itemBuilder: (context, index) => _buildPlaceholderItem(),
                );
              }

              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: items.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _buildMovieItem(
                    item,
                    isTv: isTv,
                    heroPrefix: tableName,
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildPlaceholderItem() {
    return Container(
      width: 130,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildMovieItem(
    Map<String, dynamic> item, {
    required bool isTv,
    required String heroPrefix,
  }) {
    final String? posterPath = item['poster_path'];

    // Extract rating
    double rating = 0.0;
    if (item['vote_average'] != null) {
      rating = (item['vote_average'] as num).toDouble();
    } else if (item['movies'] != null &&
        item['movies']['vote_average'] != null) {
      rating = (item['movies']['vote_average'] as num).toDouble();
    } else if (item['tv_shows'] != null &&
        item['tv_shows']['vote_average'] != null) {
      rating = (item['tv_shows']['vote_average'] as num).toDouble();
    }

    final heroTag = '$heroPrefix-${item['id']}';

    return GestureDetector(
      onTap: () async {
        // 1. Determine Table
        final tableName = isTv ? 'tv_shows' : 'movies';
        Map<String, dynamic> dataToPass = Map<String, dynamic>.from(item);

        try {
          // 2. Fetch Full Details if ID exists
          if (item['id'] != null) {
            final fullData = await _supabase
                .from(tableName)
                .select()
                .eq('id', item['id'])
                .maybeSingle(); // Use maybeSingle to avoid exception on empty

            if (fullData != null) {
              dataToPass = fullData;
            }
          }
        } catch (e) {
          debugPrint('Error fetching details for ${item['id']}: $e');
        }

        if (!mounted) return;

        // Handle name vs title mapping for TV if mostly using default/fallback
        if (isTv &&
            !dataToPass.containsKey('title') &&
            dataToPass.containsKey('name')) {
          dataToPass['title'] = dataToPass['name'];
        }

        // Ensure rating is passed correctly to detail screen if we fell back or if full data has it differently
        // (Note: full fetch usually has vote_average, so this is just a safety for fallback)
        if (!dataToPass.containsKey('vote_average') && rating > 0) {
          dataToPass['vote_average'] = rating;
        }

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailScreen(
              movieData: dataToPass,
              isMovie: !isTv,
              heroTag: heroTag,
            ),
          ),
        );
      },
      child: Container(
        width: 130, // Fixed width for consistent poster look
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: Hero(
          tag: heroTag,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SmartNetworkImage(
                  imagePath: posterPath,
                  isMovie: !isTv,
                  isPoster: true,
                  fit: BoxFit.cover,
                ),
              ),
              if (rating > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Colors.amber,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class MovieSearchDelegate extends SearchDelegate {
  final SupabaseClient supabase;

  MovieSearchDelegate({required this.supabase});

  @override
  String get searchFieldLabel => 'Search movies...';

  @override
  ThemeData appBarTheme(BuildContext context) {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: Colors.black,
      appBarTheme: const AppBarTheme(backgroundColor: Colors.black),
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        hintStyle: TextStyle(color: Colors.grey),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            query = '';
            showSuggestions(context);
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    if (query.isEmpty) return const SizedBox();

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: supabase
          .from('movies')
          .select()
          .ilike('title', '%$query%')
          .limit(20),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF00C896)),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error searching: ${snapshot.error}',
              style: const TextStyle(color: Colors.white),
            ),
          );
        }

        final results = snapshot.data ?? [];

        if (results.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.search_off, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  'No results found for "$query"',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: results.length,
          itemBuilder: (context, index) {
            final movie = results[index];

            final year =
                (movie['release_date'] as String?)?.split('-').first ?? '';

            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 16,
              ),
              leading: Hero(
                tag: 'search-${movie['id']}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SmartNetworkImage(
                    imagePath: movie['poster_path'],
                    isMovie: true,
                    isPoster: true,
                    width: 50,
                    height: 75,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              title: Text(
                movie['title'] ?? 'Unknown',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(year, style: const TextStyle(color: Colors.grey)),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MovieDetailScreen(
                      movieData: movie,
                      isMovie:
                          true, // Assuming search is only effectively for movies per prompt
                      heroTag: 'search-${movie['id']}',
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.movie_creation_outlined, size: 64, color: Colors.white12),
          SizedBox(height: 16),
          Text(
            'Search for your favorite movies',
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }
}
