class ImageUtils {
  static const String _baseUrl = 'https://image.tmdb.org/t/p/';
  static const String _originalSize = 'original';
  static const String _thumbSize = 'w500';

  /// Returns the full URL for a TMDB poster path.
  /// [path] can be a full URL (if cached/external) or a partial TMDB path.
  /// [isThumbnail] determines if we fetch w500 (default for lists) or original (for details).
  static String getPosterUrl(String? path, {bool isThumbnail = false}) {
    if (path == null || path.isEmpty) {
      return 'https://via.placeholder.com/300x450?text=No+Image';
    }

    // specific hack for external/full urls
    if (path.startsWith('http')) {
      return path;
    }

    final size = isThumbnail ? _thumbSize : _originalSize;

    // Ensure path starts with /
    final cleanPath = path.startsWith('/') ? path : '/$path';

    return '$_baseUrl$size$cleanPath';
  }
}
