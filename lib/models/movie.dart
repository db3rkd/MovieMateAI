class Movie {
  final int id;
  final String title;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final String mediaType;
  final double voteAverage;

  final int? runtime;
  final String? originalLanguage;
  final String? director;
  final int? numberOfSeasons;
  final int? numberOfEpisodes;
  final String? genres;
  final bool isWatched;
  final DateTime? addedAt;
  final Map<String, dynamic>? providers;

  Movie({
    required this.id,
    required this.title,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    required this.mediaType,
    this.voteAverage = 0.0,
    this.runtime,
    this.originalLanguage,
    this.director,
    this.numberOfSeasons,
    this.numberOfEpisodes,
    this.genres,
    this.isWatched = false,
    this.addedAt,
    this.providers,
  });

  factory Movie.fromJson(Map<String, dynamic> json) {
    // Handle runtime safely (can be int or double from DB/API)
    int? runtimeVal;
    if (json['runtime'] != null) {
      if (json['runtime'] is int) {
        runtimeVal = json['runtime'];
      } else if (json['runtime'] is double) {
        runtimeVal = (json['runtime'] as double).toInt();
      }
    }

    // Handle genres safely (can be String from DB or List from API)
    String? genresVal;
    if (json['genres'] != null) {
      if (json['genres'] is String) {
        genresVal = json['genres'];
      } else if (json['genres'] is List) {
        // API returns List<Map<String, dynamic>> usually: [{id: 1, name: "Action"}]
        final list = json['genres'] as List;
        if (list.isNotEmpty) {
          // Check if list contains Maps (API) or Strings (simple list)
          if (list.first is Map) {
            genresVal = list.map((g) => g['name'].toString()).join(', ');
          } else {
            genresVal = list.join(', ');
          }
        }
      }
    }

    return Movie(
      id: json['id'] as int,
      title: json['title'] ?? json['name'] ?? 'Unknown',
      overview: json['overview'],
      posterPath: json['poster_path'] as String?,
      backdropPath: json['backdrop_path'] as String?,
      releaseDate: json['release_date'] ?? json['first_air_date'] as String?,
      mediaType: json['media_type'] ?? 'movie',
      voteAverage: (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      runtime: runtimeVal,
      originalLanguage: json['original_language'] ?? 'en',
      director: json['director'] as String?,
      numberOfSeasons: json['number_of_seasons'] as int?,
      numberOfEpisodes: json['number_of_episodes'] as int?,
      genres: genresVal,
      isWatched: json['is_watched'] as bool? ?? false,
      addedAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
      providers: json['providers'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'name': title, // Fallback for TV
      'overview': overview,
      'poster_path': posterPath,
      'backdrop_path': backdropPath,
      'release_date': releaseDate,
      'first_air_date': releaseDate, // Fallback for TV
      'media_type': mediaType,
      'vote_average': voteAverage,
      'runtime': runtime,
      'original_language': originalLanguage,
      'director': director,
      'number_of_seasons': numberOfSeasons,
      'number_of_episodes': numberOfEpisodes,
      'genres': genres,
      'is_watched': isWatched,
      'created_at': addedAt?.toIso8601String(),
      'providers': providers,
    };
  }
}
