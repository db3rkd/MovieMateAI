import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class SmartNetworkImage extends StatelessWidget {
  final String? imagePath;
  final String? secondaryImagePath; // NEW: Secondary source
  final bool isMovie;
  final bool isPoster;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;

  const SmartNetworkImage({
    super.key,
    required this.imagePath,
    this.secondaryImagePath,
    required this.isMovie,
    required this.isPoster,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    // 1. Define Fallback Assets Map
    const posterMovie = 'assets/images/fallback_poster_movie.png';
    const posterTV = 'assets/images/fallback_poster_tv.png';
    const backdropMovie = 'assets/images/fallback_backdrop_movie.png';
    const backdropTV = 'assets/images/fallback_backdrop_tv.png';

    // 2. Determine Target Fallback Asset
    String fallbackAsset;
    if (isPoster) {
      fallbackAsset = isMovie ? posterMovie : posterTV;
    } else {
      fallbackAsset = isMovie ? backdropMovie : backdropTV;
    }

    // 3. Determine Final Path
    // Logic: Primary -> Secondary -> Asset
    String? targetPath;
    if (imagePath != null && imagePath!.trim().isNotEmpty) {
      targetPath = imagePath;
    } else if (secondaryImagePath != null &&
        secondaryImagePath!.trim().isNotEmpty) {
      targetPath = secondaryImagePath;
    }

    // 4. Null/Empty Check
    // If NO valid path is found, return Asset immediately
    if (targetPath == null) {
      return Image.asset(
        fallbackAsset,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
      );
    }

    // 5. Construct Full URL
    final String fullUrl = targetPath.startsWith('http')
        ? targetPath
        : "https://image.tmdb.org/t/p/w500$targetPath";

    // 6. Network Request
    return CachedNetworkImage(
      imageUrl: fullUrl,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment as Alignment,
      placeholder: (context, url) => Container(
        width: width,
        height: height,
        color: const Color(0xFF1C1C1C),
        child: const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF00C896),
          ),
        ),
      ),
      errorWidget: (context, url, error) {
        // If network fails (404), show asset
        return Image.asset(
          fallbackAsset,
          width: width,
          height: height,
          fit: fit,
          alignment: alignment,
        );
      },
    );
  }
}
