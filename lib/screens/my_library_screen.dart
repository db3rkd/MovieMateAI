import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'movie_detail_screen.dart';
import '../widgets/smart_network_image.dart';
import '../services/supabase_service.dart'; // NEW IMPORT
import 'package:vibemon/l10n/app_localizations.dart';
import '../models/movie.dart';
// import '../utils/connection_helper.dart'; // Unused

enum SortOption { dateAdded, rating, releaseDate }

class MyLibraryScreen extends StatefulWidget {
  const MyLibraryScreen({super.key});

  @override
  State<MyLibraryScreen> createState() => _MyLibraryScreenState();
}

class _MyLibraryScreenState extends State<MyLibraryScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseClient _supabase = Supabase.instance.client;
  final SupabaseService _supabaseService = SupabaseService();

  late TabController _tabController;
  List<Movie> _items = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Filter State (Movie/TV) - applied LOCALLY on the list
  String _selectedFilter = 'movie'; // 'movie' or 'tv'
  SortOption _currentSortOption = SortOption.dateAdded;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabSelection);
    _fetchLibraryItems(); // Fetch initial data for first tab
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    if (!_tabController.indexIsChanging) {
      _fetchLibraryItems();
    }
  }

  Future<void> _fetchLibraryItems() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _items = [];
    });

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception("Please sign in.");
      }

      // Check and move reminders whose release date has arrived
      await _supabaseService.checkAndMoveReleasedReminders();

      String filter = 'watchlist'; // Default
      switch (_tabController.index) {
        case 0:
          filter = 'watchlist';
          break;
        case 1:
          filter = 'reminders';
          break;
        case 2:
          filter = 'history';
          break;
      }

      final items = await _supabaseService.getLibraryItems(filter: filter);

      if (mounted) {
        setState(() {
          _items = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1C),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header & TabBar
            Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        AppLocalizations.of(context)!.myLibrary,
                        style: GoogleFonts.poppins(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      // Sort Button
                      PopupMenuButton<SortOption>(
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Icon(Icons.sort, color: Colors.white),
                        ),
                        color: const Color(0xFF1E1E21),
                        onSelected: (SortOption result) {
                          setState(() {
                            _currentSortOption = result;
                          });
                        },
                        itemBuilder: (BuildContext context) =>
                            <PopupMenuEntry<SortOption>>[
                              const PopupMenuItem<SortOption>(
                                value: SortOption.dateAdded,
                                child: Text(
                                  'Date Added (Newest)',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                              const PopupMenuItem<SortOption>(
                                value: SortOption.rating,
                                child: Text(
                                  'Rating (High to Low)',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                              const PopupMenuItem<SortOption>(
                                value: SortOption.releaseDate,
                                child: Text(
                                  'Release Date (Newest)',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TabBar(
                    controller: _tabController,
                    indicatorColor: const Color(0xFF00FFC2),
                    labelColor: const Color(0xFF00FFC2),
                    unselectedLabelColor: Colors.white.withOpacity(0.5),
                    labelStyle: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    dividerColor: Colors.transparent,
                    tabs: [
                      Tab(icon: const Icon(Icons.bookmark_border), text: AppLocalizations.of(context)!.watchlist),
                      Tab(
                        icon: const Icon(Icons.notifications_active_outlined),
                        text: AppLocalizations.of(context)!.reminders,
                      ),
                      Tab(icon: const Icon(Icons.history), text: AppLocalizations.of(context)!.history),
                    ],
                  ),
                ],
              ),
            ),

            // Filter Chips (Global for the list)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _buildFilterChip(
                      AppLocalizations.of(context)!.movies,
                      "movie",
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildFilterChip(
                      AppLocalizations.of(context)!.tvSeries,
                      "tv",
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF00FFC2)),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!);
    }

    // Filter Items based on MEDIA TYPE (Chips)
    final filteredItems = _items.where((item) {
      return item.mediaType == _selectedFilter;
    }).toList();

    // Sort Items
    filteredItems.sort((a, b) {
      switch (_currentSortOption) {
        case SortOption.dateAdded:
          // Fallback to ID if addedAt is null (though DB should provide it)
          final dateA = a.addedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final dateB = b.addedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return dateB.compareTo(dateA); // Newest first
        case SortOption.rating:
          return b.voteAverage.compareTo(a.voteAverage); // High to Low
        case SortOption.releaseDate:
          final dateA =
              DateTime.tryParse(a.releaseDate ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);
          final dateB =
              DateTime.tryParse(b.releaseDate ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);
          return dateB.compareTo(dateA); // Newest first
      }
    });

    if (filteredItems.isEmpty) {
      return _buildEmptyState();
    }

    return _buildMovieGrid(filteredItems);
  }

  Widget _buildMovieGrid(List<Movie> movies) {
    return RefreshIndicator(
      onRefresh: _fetchLibraryItems,
      color: const Color(0xFF00FFC2),
      backgroundColor: const Color(0xFF1C1C1C),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.65,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: movies.length,
        itemBuilder: (context, index) {
          final movie = movies[index];
          // Show date if in Reminders tab (index 1)
          final showDate = _tabController.index == 1;
          return _buildMovieCard(movie, showDate: showDate);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    String message = AppLocalizations.of(context)!.noResults;
    if (_tabController.index == 0)
      message = AppLocalizations.of(context)!.watchlistEmpty;
    else if (_tabController.index == 1)
      message = AppLocalizations.of(context)!.remindersEmpty;
    else if (_tabController.index == 2)
      message = AppLocalizations.of(context)!.historyEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/fallback_poster_movie.png',
            height: 120,
            opacity: const AlwaysStoppedAnimation(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.7),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Try changing filters or saving items.",
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.4),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
          const SizedBox(height: 16),
          Text(
            'Oops!',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: Colors.white70),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _fetchLibraryItems,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00FFC2),
              foregroundColor: Colors.white,
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildMovieCard(Movie movie, {bool showDate = false}) {
    final posterPath = movie.posterPath;
    final isMovie = movie.mediaType == 'movie';
    final voteAverage = movie.voteAverage;
    final dateStr = movie.releaseDate;

    return GestureDetector(
      onTap: () {
        final movieMap = movie.toJson();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailScreen(
              movieData: movieMap,
              isMovie: isMovie,
              heroTag: 'library-${movie.id}',
            ),
          ),
        ).then((_) => _fetchLibraryItems());
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Hero(
          tag: 'library-${movie.id}',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                SmartNetworkImage(
                  imagePath: posterPath,
                  isMovie: isMovie,
                  isPoster: true,
                  fit: BoxFit.cover,
                ),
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
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: showDate
                        ? Text(
                            _formatDate(dateStr),
                            style: GoogleFonts.poppins(
                              color: const Color(0xFF00FFC2),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                (voteAverage).toStringAsFixed(1),
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                if (movie.isWatched)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(
                          0xFFBC13FE,
                        ).withOpacity(0.8), // Electric Purple
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(4),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, {double? width}) {
    final isSelected = _selectedFilter == value;
    return SizedBox(
      width: width,
      child: GestureDetector(
        onTap: () {
          _onFilterChanged(value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF00FFC2).withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF00FFC2)
                  : Colors.white.withOpacity(0.2),
              width: 1.5,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF00FFC2).withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 0),
                    ),
                  ]
                : [],
          ),
          child: Text(
            label,
            style: GoogleFonts.outfit(
              color: isSelected ? const Color(0xFF00FFC2) : Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return "Unknown";
    final date = DateTime.tryParse(dateStr);
    if (date == null) return "Unknown";
    const months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    return "${date.day} ${months[date.month - 1]}";
  }
}
