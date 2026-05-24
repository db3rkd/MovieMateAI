import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/supabase_service.dart'; // NEW IMPORT
import 'package:vibemon/l10n/app_localizations.dart';
import 'movie_detail_screen.dart';
import '../utils/connection_helper.dart';
import '../widgets/smart_network_image.dart';

class ExploreMoodScreen extends StatefulWidget {
  const ExploreMoodScreen({super.key});

  @override
  State<ExploreMoodScreen> createState() => _ExploreMoodScreenState();
}

class _ExploreMoodScreenState extends State<ExploreMoodScreen> {
  // Colors
  final Color _bgColor = const Color(0xFF1C1C1C);
  final Color _accentColor = const Color(0xFF00C896);

  // Mappings
  final Map<String, List<String>> _moods = {
    'Energy': ['Aggressive Discharge', 'Inspiring Enthusiasm', 'Fun Adventure'],
    'Calm': ['Mind-Clearing Escape', 'Soothing Melancholy'],
    'Curiosity': ['Knowledge & Perspective', 'Philosophical Journey'],
    'Comfort': ['Emotional Empathy'],
  };

  final Map<String, int> _moodIds = {
    'Aggressive Discharge': 0,
    'Inspiring Enthusiasm': 1,
    'Fun Adventure': 2,
    'Mind-Clearing Escape': 3,
    'Soothing Melancholy': 4,
    'Knowledge & Perspective': 5,
    'Philosophical Journey': 6,
    'Emotional Empathy': 8,
  };

  final List<String> _years = [
    'All',
    '1980-1990',
    '1990-2000',
    '2000-2010',
    '2010-2020',
    '2020+',
  ];

  final List<String> _languages = [
    'All',
    'ar',
    'cn',
    'da',
    'de',
    'el',
    'en',
    'es',
    'fa',
    'fi',
    'fr',
    'ga',
    'hi',
    'hu',
    'is',
    'it',
    'ja',
    'ka',
    'kn',
    'ko',
    'ml',
    'nl',
    'no',
    'pa',
    'pl',
    'pt',
    'ro',
    'ru',
    'sh',
    'sr',
    'sv',
    'ta',
    'te',
    'tl',
    'tr',
    'zh',
  ];

  // State
  String? _selectedMood;
  String? _selectedSubMood;
  double _minRating = 7.0;
  String _selectedYear = 'All';
  String _selectedLanguage = 'All';
  bool _isLoading = false;
  List<Map<String, dynamic>> _results = [];
  bool _hasSearched = false;
  bool _isMovieResults = true;

  Future<void> _search(bool isMovie) async {
    if (_selectedSubMood == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a specific mood first')),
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

    // Log Analytics (Existing - you might want to remove or keep as duplicate, but request says "Upgrade")
    // await AnalyticsService.logAction(
    //   'explore_mood_search',
    //   details: 'Selected Mood: $_selectedMood - $_selectedSubMood',
    // );

    // NEW: Log via SupabaseService
    final actionType = isMovie ? 'mood_search_movie' : 'mood_search_tv';
    final detailsMap = 'Selected Moods: $_selectedMood > $_selectedSubMood';

    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _isMovieResults = isMovie;
      _results = [];
    });

    try {
      final table = isMovie ? 'movies' : 'tv_shows';
      final dateColumn = isMovie ? 'release_date' : 'first_air_date';
      final titleColumn = isMovie ? 'title' : 'name';

      // 🔥 DÜZELTME BURADA YAPILDI:
      // 1. 'genres' ve 'backdrop_path' eklendi.
      String selectString =
          'id, $titleColumn, poster_path, vote_average, $dateColumn, overview, original_language, genres, backdrop_path';

      // 2. Eğer Film ise 'director' sütununu da iste.
      if (isMovie) {
        selectString += ', director';
      }

      var query = Supabase.instance.client
          .from(table)
          .select(selectString)
          .eq('overview_category', _moodIds[_selectedSubMood]!)
          .gte('vote_average', _minRating);

      if (_selectedLanguage != 'All') {
        query = query.eq('original_language', _selectedLanguage);
      }

      if (_selectedYear != 'All') {
        if (_selectedYear == '2020+') {
          query = query.gte(dateColumn, '2020-01-01');
        } else {
          final parts = _selectedYear.split('-');
          final startYear = parts[0];
          final endYear = parts[1];
          query = query
              .gte(dateColumn, '$startYear-01-01')
              .lte(dateColumn, '$endYear-12-31');
        }
      }

      // Limit results
      final response = await query.limit(50);

      // Log Success
      SupabaseService().logAction(
        actionType: actionType,
        details: detailsMap,
        isSuccess: true,
      );

      if (mounted) {
        setState(() {
          _results = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      // Log Error
      SupabaseService().logAction(
        actionType: actionType,
        details: '$detailsMap | Error: $e',
        isSuccess: false,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error fetching ${isMovie ? 'movies' : 'TV shows'}: $e',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildMoodSelector(),
              const SizedBox(height: 24),
              _buildFilters(),
              const SizedBox(height: 32),
              _buildActionButtons(),
              const SizedBox(height: 32),
              _buildResults(),
              const SizedBox(height: 80), // Bottom padding for nav bar
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)!.exploreByMood,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppLocalizations.of(context)!.howFeeling,
          style: GoogleFonts.poppins(color: Colors.white54, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildMoodSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _moods.keys.map((mood) {
              final isSelected = _selectedMood == mood;
              return Padding(
                padding: const EdgeInsets.only(right: 1),
                child: ChoiceChip(
                  labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  label: Text(_getLocalizedMood(mood, context)),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _selectedMood = selected ? mood : null;
                      _selectedSubMood = null;
                    });
                  },
                  backgroundColor: Colors.white.withOpacity(0.05),
                  selectedColor: _accentColor,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected ? Colors.transparent : Colors.white24,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (_selectedMood != null) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _moods[_selectedMood]!.map((subMood) {
              final isSelected = _selectedSubMood == subMood;
              return ChoiceChip(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                label: Text(_getLocalizedSubMood(subMood, context)),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedSubMood = selected ? subMood : null;
                  });
                },
                backgroundColor: Colors.white.withOpacity(0.05),
                selectedColor: _accentColor.withOpacity(0.8),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? _accentColor : Colors.white12,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)!.filters,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),

        // Year & Language Row
        Row(
          children: [
            Expanded(
              child: _buildDropdown(
                AppLocalizations.of(context)!.year,
                _selectedYear,
                _years,
                (val) => setState(() => _selectedYear = val!),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildDropdown(
                AppLocalizations.of(context)!.language,
                _selectedLanguage,
                _languages,
                (val) => setState(() => _selectedLanguage = val!),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Rating Slider
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppLocalizations.of(context)!.minRating,
              style: TextStyle(color: Colors.white70),
            ),
            Text(
              _minRating.toStringAsFixed(1),
              style: TextStyle(
                color: _accentColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: _accentColor,
            inactiveTrackColor: Colors.white10,
            thumbColor: _accentColor,
            overlayColor: _accentColor.withOpacity(0.2),
          ),
          child: Slider(
            value: _minRating,
            min: 0.0,
            max: 10.0,
            divisions: 100,
            onChanged: (val) => setState(() => _minRating = val),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white10),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: const Color(0xFF2C2C2C),
              style: const TextStyle(color: Colors.white),
              icon: Icon(Icons.keyboard_arrow_down, color: _accentColor),
              items: items.map((item) {
                return DropdownMenuItem(
                  value: item,
                  child: Text(item.toUpperCase()),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: _buildNeonButton(
            AppLocalizations.of(context)!.findMovies,
            Icons.movie,
            () => _search(true),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildNeonButton(
            AppLocalizations.of(context)!.findTvShows,
            Icons.tv,
            () => _search(false),
          ),
        ),
      ],
    );
  }

  Widget _buildNeonButton(String text, IconData icon, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: _isLoading ? null : onTap,
      style:
          ElevatedButton.styleFrom(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: _accentColor.withOpacity(0.5)),
            ),
            elevation: 0,
            shadowColor: _accentColor.withOpacity(0.5),
          ).copyWith(
            elevation: MaterialStateProperty.resolveWith((states) {
              if (states.contains(MaterialState.pressed)) return 0;
              return 8;
            }),
          ),
      child: _isLoading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: _accentColor),
                const SizedBox(height: 4),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildResults() {
    if (!_hasSearched) return const SizedBox.shrink();

    if (_results.isEmpty && !_isLoading) {
      return Center(
        child: Column(
          children: [
            Icon(Icons.search_off, size: 48, color: Colors.white24),
            const SizedBox(height: 16),
            Text(
              "No ${_isMovieResults ? 'movies' : 'TV shows'} found",
              style: TextStyle(color: Colors.white54),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final item = _results[index];
        final posterPath = item['poster_path'];

        final title = _isMovieResults ? item['title'] : item['name'];
        final date = _isMovieResults
            ? item['release_date']
            : item['first_air_date'];

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MovieDetailScreen(
                  movieData: {
                    ...item,
                    'title': title, // Normalize title key
                    'release_date': date, // Normalize date key
                  },
                  isMovie:
                      _isMovieResults, // Assuming this property exists in MovieDetailScreen otherwise pass as normal
                  heroTag: 'mood-${item['id']}',
                ),
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Colors.white.withOpacity(0.05),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: 'mood-${item['id']}',
                        child: SmartNetworkImage(
                          imagePath: posterPath,
                          isMovie: _isMovieResults,
                          isPoster: true,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                (item['vote_average'] as num).toStringAsFixed(
                                  1,
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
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
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title ?? 'Unknown',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (date as String?)?.split('-').first ?? 'Unknown',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _getLocalizedMood(String moodCheck, BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    switch (moodCheck) {
      case 'Energy':
        return loc.moodEnergy;
      case 'Calm':
        return loc.moodCalm;
      case 'Curiosity':
        return loc.moodCuriosity;
      case 'Comfort':
        return loc.moodComfort;
      default:
        return moodCheck;
    }
  }

  String _getLocalizedSubMood(String subMood, BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    switch (subMood) {
      case 'Aggressive Discharge': return loc.subMoodAggressive;
      case 'Inspiring Enthusiasm': return loc.subMoodInspiring;
      case 'Fun Adventure': return loc.subMoodAdventure;
      case 'Mind-Clearing Escape': return loc.subMoodEscape;
      case 'Soothing Melancholy': return loc.subMoodMelancholy;
      case 'Knowledge & Perspective': return loc.subMoodKnowledge;
      case 'Philosophical Journey': return loc.subMoodPhilosophical;
      case 'Emotional Empathy': return loc.subMoodEmpathy;
      default: return subMood;
    }
  }
}
