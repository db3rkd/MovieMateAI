import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'movie_detail_screen.dart';
import '../widgets/smart_network_image.dart';

import '../services/analytics_service.dart';

class FindSimilarScreen extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final bool isMovie;
  final String? sourceDirector;

  const FindSimilarScreen({
    super.key,
    required this.items,
    required this.isMovie,
    this.sourceDirector,
  });

  @override
  State<FindSimilarScreen> createState() => _FindSimilarScreenState();
}

class _FindSimilarScreenState extends State<FindSimilarScreen> {
  @override
  void initState() {
    super.initState();
    AnalyticsService.logAction(
      'find_similar_viewed',
      details: 'Source Director: ${widget.sourceDirector ?? "Unknown"}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    final double carouselHeight = screenHeight * 0.55;

    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          widget.isMovie ? "Similar Movies" : "Similar TV Shows",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: widget.items.isEmpty
          ? Center(
              child: Text(
                "No similar items found.",
                style: GoogleFonts.poppins(color: Colors.white54),
              ),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                // --- CAROUSEL SECTION ---
                SizedBox(
                  height: carouselHeight,
                  child: CarouselSlider.builder(
                    itemCount: widget.items.length,
                    options: CarouselOptions(
                      height: carouselHeight,
                      viewportFraction: 0.65,
                      enlargeCenterPage: true,
                      enableInfiniteScroll: false,
                      scrollDirection: Axis.horizontal,
                      autoPlay: false,
                    ),
                    itemBuilder: (context, index, realIndex) {
                      return _buildMovieCard(widget.items[index]);
                    },
                  ),
                ),

                // --- BOTTOM SECTION (Placeholder) ---
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      image: DecorationImage(
                        image: AssetImage('assets/pointingMonster.png'),
                        fit: BoxFit.cover,
                      ),
                    ),
                    // You can add assets or other widgets here later
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildMovieCard(Map<String, dynamic> item) {
    final title = item['title'] ?? item['name'] ?? 'Unknown';
    final posterPath = item['poster_path'] ?? item['poster_url'];

    // Logic to check if the director is the same
    final String? currentDirector = item['director']?.toString();
    final String? sourceDirector = widget.sourceDirector;

    final bool isSameDirector =
        currentDirector != null &&
        sourceDirector != null &&
        currentDirector.isNotEmpty &&
        sourceDirector.isNotEmpty &&
        currentDirector.trim().toLowerCase() ==
            sourceDirector.trim().toLowerCase();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailScreen(
              movieData: item,
              isMovie: widget.isMovie,
              heroTag: 'similar-${item['id']}',
            ),
          ),
        );
      },
      child: Center(
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00C896).withOpacity(0.4), // Neon glow
                  blurRadius: 15,
                  spreadRadius: 1,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'similar-${item['id']}',
                    child: SmartNetworkImage(
                      imagePath: posterPath,
                      isMovie: widget.isMovie,
                      isPoster: true,
                      fit: BoxFit.cover,
                    ),
                  ),
                  // Rating Badge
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            (item['vote_average'] ?? 0.0).toStringAsFixed(1),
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
                  // Gradient Overlay for Title
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.9),
                          ],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (currentDirector != null &&
                              currentDirector.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: isSameDirector
                                  ? Text(
                                      "✨ Same Director: $currentDirector",
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        color: const Color(0xFF00C896),
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    )
                                  : Text(
                                      "Director: $currentDirector",
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                      ),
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
        ),
      ),
    );
  }
}
