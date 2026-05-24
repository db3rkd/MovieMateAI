import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/movie.dart';
import '../widgets/smart_network_image.dart';
import '../services/supabase_service.dart';
import '../services/notification_service.dart';
import '../services/tmdb_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sliver_tools/sliver_tools.dart';
import 'package:vibemon/l10n/app_localizations.dart';
import 'movie_detail_screen.dart'; // NEW IMPORT

class UpcomingReleasesScreen extends StatefulWidget {
  const UpcomingReleasesScreen({super.key});

  @override
  State<UpcomingReleasesScreen> createState() => _UpcomingReleasesScreenState();
}

class _UpcomingReleasesScreenState extends State<UpcomingReleasesScreen> {
  final SupabaseService _supabaseService = SupabaseService();

  // Toggle State: true = Movies, false = TV Series
  bool _isMovies = true;
  late Future<List<Movie>> _upcomingFuture;
  Set<int> _remindedIds = {};
  String _selectedLanguage = 'All';

  final Map<String, String> languageMap = {
    'All': 'All', // Will be localized in build or mapped dynamically
    'en': 'English',
    'tr': 'Turkish',
    'fr': 'French',
    'es': 'Spanish',
    'de': 'German',
    'it': 'Italian',
    'pt': 'Portuguese',
    'ja': 'Japanese',
    'ko': 'Korean',
    'zh': 'Chinese',
    'hi': 'Hindi',
  };

  @override
  void initState() {
    super.initState();
    _refresh();
    _fetchReminders();
  }

  Future<void> _fetchReminders() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      final ids = await _supabaseService.getRemindedItemIds(user.id);
      if (mounted) {
        setState(() {
          _remindedIds = ids.toSet();
        });
      }
    }
  }

  void _refresh() {
    setState(() {
      _upcomingFuture = _supabaseService.getUpcoming(
        _isMovies ? 'movie' : 'tv',
      );
    });
  }

  void _toggleType(bool isMovies) {
    if (_isMovies != isMovies) {
      setState(() {
        _isMovies = isMovies;
      });
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505), // Deep Black
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            const SizedBox(height: 16),
            _buildSegmentedControl(),
            const SizedBox(height: 16),
            _buildLanguageFilter(),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Movie>>(
                future: _upcomingFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF00FFC2),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        "Error loading data",
                        style: GoogleFonts.outfit(color: Colors.white),
                      ),
                    );
                  }

                  final allItems = snapshot.data ?? [];
                  if (allItems.isEmpty) {
                    return Center(
                      child: Text(
                        AppLocalizations.of(context)!.noUpcoming,
                        style: GoogleFonts.outfit(color: Colors.white54),
                      ),
                    );
                  }

                  // Client-side filtering
                  final items = _selectedLanguage == 'All'
                      ? allItems
                      : allItems
                            .where(
                              (m) =>
                                  (m.originalLanguage ?? 'en').toLowerCase() ==
                                  _selectedLanguage.toLowerCase(),
                            )
                            .toList();

                  print(
                    "DEBUG: Upcoming Filter - Fetched: ${allItems.length}, Shown: ${items.length}, Filter: $_selectedLanguage",
                  );

                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        "${AppLocalizations.of(context)!.noUpcoming} (${languageMap[_selectedLanguage]}).",
                        style: GoogleFonts.outfit(color: Colors.white54),
                      ),
                    );
                  }

                  // Grouping Logic
                  final groupedItems = <String, List<Movie>>{};
                  for (var item in items) {
                    final dateStr = item.releaseDate;
                    if (dateStr == null) continue;

                    final date = DateTime.tryParse(dateStr);
                    if (date == null) continue;

                    final key = "${_getMonthName(date.month)} ${date.year}";
                    if (!groupedItems.containsKey(key)) {
                      groupedItems[key] = [];
                    }
                    groupedItems[key]!.add(item);
                  }

                  if (groupedItems.isEmpty) {
                    return Center(
                      child: Text(
                        "No valid dates found.",
                        style: GoogleFonts.outfit(color: Colors.white54),
                      ),
                    );
                  }

                  return CustomScrollView(
                    slivers: [
                      /* SliverSafeArea(
                        sliver:  // Wrap logic if needed, but basic list is fine
                      ), */
                      // Iterate over groups
                      for (var key in groupedItems.keys)
                        MultiSliver(
                          pushPinnedChildren:
                              true, // This enables the "push" effect
                          children: [
                            SliverPinnedHeader(
                              child: _buildStickyMonthHeader(key),
                            ),
                            SliverList(
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final group = groupedItems[key]!;
                                return _buildReleaseCard(group[index]);
                              }, childCount: groupedItems[key]!.length),
                            ),
                          ],
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 80)),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context)!.comingSoon,
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                AppLocalizations.of(context)!.dontMissHype,
                style: GoogleFonts.outfit(fontSize: 14, color: Colors.white54),
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Notifications enabled!")),
                  );
                },
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E21),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Icon(
                    Icons.notifications_active_outlined,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedControl() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E21),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              alignment: _isMovies
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00FFC2), Color(0xFF00E5FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00FFC2).withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _toggleType(true), // Use helper
                    behavior: HitTestBehavior.translucent,
                    child: Center(
                      child: Text(
                        AppLocalizations.of(context)!.movies,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _toggleType(false), // Use helper
                    behavior: HitTestBehavior.translucent,
                    child: Center(
                      child: Text(
                        AppLocalizations.of(context)!.tvSeries,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStickyMonthHeader(String monthYear) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: const Color(
            0xFF050505,
          ).withOpacity(0.85), // Semi-transparent background
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFF00FFC2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                monthYear.toUpperCase(),
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReleaseCard(Movie item) {
    // Parse date safely
    final dateStr = item.releaseDate ?? '';
    final date = DateTime.tryParse(dateStr) ?? DateTime.now();

    // Format day: "15"
    final day = date.day.toString();
    // Format weekday: "FRI"
    final weekday = _getWeekdayName(date.weekday);

    final posterPath = item.posterPath;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 110,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.03),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Row(
              children: [
                // Poster
                Hero(
                  tag: 'upcoming-${item.id}',
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MovieDetailScreen(
                            movieData: item.toJson(),
                            isMovie: _isMovies,
                            heroTag: 'upcoming-${item.id}',
                          ),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 80,
                      height: double.infinity,
                      child: SmartNetworkImage(
                        imagePath: posterPath,
                        isMovie: true,
                        isPoster: true,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),

                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isMovies ? "Movie" : "TV Series",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: const Color(0xFF00FFC2),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        // --- PROVIDERS ROW ---
                        if (item.providers != null &&
                            item.providers!['flatrate'] != null) ...[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: (item.providers!['flatrate'] as List)
                                  .take(3) // Limit to 3 to prevent overflow
                                  .map<Widget>((p) {
                                    final logoPath = p['logo_path'];
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white12,
                                            width: 1,
                                          ),
                                          image: DecorationImage(
                                            image: NetworkImage(
                                              'https://image.tmdb.org/t/p/w200$logoPath',
                                            ),
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                    );
                                  })
                                  .toList(),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        // ---------------------
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: Colors.white38,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$weekday, $day', // "FRI, 15"
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: Colors.white54,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Action
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: IconButton(
                    onPressed: () async {
                      final user = Supabase.instance.client.auth.currentUser;
                      if (user == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Please login to set reminders."),
                          ),
                        );
                        return;
                      }

                      final bool currentlyActive = _remindedIds.contains(
                        item.id,
                      );

                      if (currentlyActive) {
                        // Cancel Logic
                        try {
                          await _supabaseService.toggleReminder(
                            movie: item,
                            mediaType: _isMovies ? 'movie' : 'tv',
                            isActive: false,
                          );

                          await NotificationService().cancelNotification(
                            item.id,
                          );

                          setState(() {
                            _remindedIds.remove(item.id);
                          });

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Reminder removed."),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Error removing reminder: $e"),
                              ),
                            );
                          }
                        }
                      } else {
                        // Schedule Logic
                        // 1. Ensure permissions are requested first
                        await NotificationService().requestPermissions();

                        // Short Press = Real Schedule
                        _scheduleNotification(item, false);
                      }
                    },
                    onLongPress: () async {
                      await NotificationService().requestPermissions();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Scheduling Test (5s)..."),
                          ),
                        );
                      }
                      _scheduleNotification(item, true); // Test Mode
                    },

                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.05),
                    ),
                    icon: Icon(
                      _remindedIds.contains(item.id)
                          ? Icons.notifications_active
                          : Icons.notifications_none_rounded,
                      color: _remindedIds.contains(item.id)
                          ? const Color(0xFF00FFC2)
                          : Colors.white70,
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

  String _getMonthName(int month) {
    const months = [
      "January",
      "February",
      "March",
      "April",
      "May",
      "June",
      "July",
      "August",
      "September",
      "October",
      "November",
      "December",
    ];
    return months[month - 1];
  }

  String _getWeekdayName(int weekday) {
    const days = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"];
    return days[weekday - 1];
  }

  Widget _buildLanguageFilter() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        itemCount: languageMap.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final key = languageMap.keys.elementAt(index);
          final label = languageMap[key]!;
          final isSelected = _selectedLanguage == key;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedLanguage = key;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF00FFC2)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? const Color(0xFF00FFC2) : Colors.white24,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF00FFC2).withOpacity(0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [],
              ),
              child: Center(
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: isSelected ? Colors.black : Colors.white,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _scheduleNotification(Movie item, bool isTestMode) async {
    try {
      // 1. Request Permissions
      await NotificationService().requestPermissions();

      // 2. Determine Date String
      String bestDateStr = item.releaseDate ?? '';

      if (!_isMovies) {
        // TV Series Logic: Fetch next episode
        try {
          final tmdbService = TmdbService();
          final details = await tmdbService.getTVDetails(item.id);
          if (details != null && details['next_episode_to_air'] != null) {
            final nextEp = details['next_episode_to_air'];
            if (nextEp['air_date'] != null) {
              bestDateStr = nextEp['air_date'];
            }
          }
        } catch (e) {
          print("Error fetching TV details: $e");
        }
      }

      if (bestDateStr.isEmpty && !isTestMode) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("No valid release date found.")),
          );
        }
        return;
      }

      // If test mode and no date, use now. Real mode will fail if empty (caught above)
      if (isTestMode && bestDateStr.isEmpty) {
        bestDateStr = DateTime.now().toString();
      }

      // 3. Schedule via Service
      await NotificationService().scheduleReleaseNotification(
        id: item.id,
        title: "Reminder: ${item.title}",
        body: _isMovies
            ? "Movie releasing today! 🍿"
            : "New episode airing today! 📺",
        releaseDate: bestDateStr,
        isTestMode: isTestMode,
      );

      // 4. Update Database
      await _supabaseService.toggleReminder(
        movie: item,
        mediaType: _isMovies ? 'movie' : 'tv',
        isActive: true,
      );

      // 5. Update UI
      setState(() {
        _remindedIds.add(item.id);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isTestMode
                  ? "Test Notification Scheduled (5s)"
                  : "Reminder set for ${item.title}",
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error scheduling: $e")));
      }
    }
  }
}
