import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../models/movie.dart';

class SupabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// 1. Fetch Upcoming Releases via Edge Function
  Future<List<Movie>> getUpcoming(String type) async {
    try {
      // Query the cache table directly
      final response = await _supabase
          .from('upcoming_cache')
          .select('*') // Includes original_language
          .eq('media_type', type)
          .order('release_date', ascending: true); // Sort chronologically

      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => Movie.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error in getUpcoming: $e');
      return [];
    }
  }

  /// 2. Toggle Reminder (Upsert)
  /// Ensures 'media_type' is saved correctly for TV series.
  // Reminder (Bildirim) Fonksiyonu
  Future<void> toggleReminder({
    required Movie movie, // 👈 DEĞİŞİKLİK: Tüm objeyi alıyoruz
    required String mediaType,
    required bool isActive,
  }) async {
    final userId = _supabase.auth.currentUser!.id;
    final id = movie.id;

    print(
      'DEBUG: toggleReminder called for: ${movie.title}, Active: $isActive',
    );

    try {
      // 1. ADIM: EĞER AKTİF EDİYORSAK, ÖNCE DETAYLARI KAYDET (CACHE)
      if (isActive) {
        await _upsertMovieDetails(movie, mediaType);
      }

      // 2. ADIM: Saved_Items Tablosunu Yönet
      final existing = await _supabase
          .from('saved_items')
          .select()
          .eq('user_id', userId)
          .eq('movie_id', id)
          .maybeSingle();

      if (isActive) {
        // Adding Reminder
        final isWatched = existing != null ? existing['is_watched'] : null;

        await _supabase.from('saved_items').upsert({
          'user_id': userId,
          'movie_id': id,
          'media_type': mediaType,
          'has_reminder': true,
          'is_watched': isWatched,
          // created_at'i burada güncellemek istemeyebilirsin, orijinal tarih kalsın
        }, onConflict: 'user_id, movie_id');
        print('DEBUG: Reminder Upsert success.');
      } else {
        // Removing Reminder
        final isWatched = existing != null ? existing['is_watched'] : null;

        if (isWatched != null) {
          // Listede var, sadece reminder'ı kapa
          await _supabase
              .from('saved_items')
              .update({'has_reminder': false})
              .match({'user_id': userId, 'movie_id': id});
        } else {
          // Listede yok, tamamen sil
          await _supabase
              .from('saved_items')
              .delete()
              .eq('user_id', userId)
              .eq('movie_id', id);
        }
        print('DEBUG: Reminder Remove success.');
      }
    } catch (e) {
      print('DEBUG: Reminder ERROR: $e');
      throw Exception('Bildirim güncellenemedi: $e');
    }
  }

  /// 3. Get Library Items with RPC Optimization
  Future<List<Movie>> getLibraryItems({required String filter}) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    try {
      // Use RPC to fetch joined data in one go
      final response = await _supabase.rpc(
        'get_library_items_rpc',
        params: {'user_id_param': user.id, 'filter_param': filter},
      );

      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) {
        // Ensure proper mapping if RPC return structure differs slightly,
        // but assuming it returns columns matching Movie.fromJson expectation
        // plus 'media_type' which is crucial.
        return Movie.fromJson(json);
      }).toList();
    } catch (e) {
      debugPrint('Error in getLibraryItems (RPC): $e');
      // Fallback or rethrow? Let's just return empty list to not crash UI
      return [];
    }
  }

  // Method to get reminded item IDs (needed for UpcomingReleasesScreen badge state)
  Future<List<int>> getRemindedItemIds(String userId) async {
    try {
      final response = await _supabase
          .from('saved_items')
          .select('movie_id')
          .eq('user_id', userId)
          .eq('has_reminder', true);

      return (response as List).map((e) => e['movie_id'] as int).toList();
    } catch (e) {
      return [];
    }
  }

  /// Checks items in reminders and moves them to watchlist if their release date has arrived.
  Future<void> checkAndMoveReleasedReminders() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      final items = await getLibraryItems(filter: 'reminders');
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day); // To compare dates ignoring time

      for (final item in items) {
        if (item.releaseDate != null) {
          final releaseDate = DateTime.tryParse(item.releaseDate!);
          if (releaseDate != null) {
            final releaseDay = DateTime(releaseDate.year, releaseDate.month, releaseDate.day);
            // If the release date is today or in the past
            if (releaseDay.isBefore(today) || releaseDay.isAtSameMomentAs(today)) {
              // Move to watchlist: set is_watched to false, has_reminder to false
              await _supabase.from('saved_items').update({
                'is_watched': false,
                'has_reminder': false,
              }).match({
                'user_id': user.id,
                'movie_id': item.id,
                'media_type': item.mediaType,
              });
              print('DEBUG: Moved ${item.title} from reminders to watchlist.');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error moving released reminders: $e');
    }
  }

  /// Check if a movie is saved and its watched status.
  Future<Map<String, bool>> checkStatus({
    required String userId,
    required int movieId,
    required String mediaType,
  }) async {
    try {
      final response = await _supabase
          .from('saved_items')
          .select('is_watched')
          .eq('user_id', userId)
          .eq('movie_id', movieId)
          .eq('media_type', mediaType)
          .maybeSingle();

      if (response != null) {
        return {
          'isSaved': true,
          'isWatched': response['is_watched'] as bool? ?? false,
        };
      } else {
        return {'isSaved': false, 'isWatched': false};
      }
    } catch (e) {
      return {'isSaved': false, 'isWatched': false};
    }
  }

  // Watchlist (Listeme Ekle/Çıkar) Fonksiyonu
  Future<void> toggleSave({
    required Movie movie, // 👈 DEĞİŞİKLİK: Sadece ID değil, tüm objeyi alıyoruz
    required String mediaType,
    required bool shouldSave,
  }) async {
    final userId = _supabase.auth.currentUser!.id;
    final movieId = movie.id;

    print('DEBUG: toggleSave called for: ${movie.title}, Save: $shouldSave');

    try {
      // 1. ADIM: EĞER EKLİYORSAK, ÖNCE DETAYLARI VERİTABANINA YAZ (CACHE)
      if (shouldSave) {
        await _upsertMovieDetails(movie, mediaType);
      }

      // 2. ADIM: Saved_Items Tablosunu Yönet (Mevcut mantığın)
      final existing = await _supabase
          .from('saved_items')
          .select()
          .eq('user_id', userId)
          .eq('movie_id', movieId)
          .maybeSingle();

      if (shouldSave) {
        // Add to Watchlist
        final hasReminder = existing != null
            ? (existing['has_reminder'] ?? false)
            : false;

        await _supabase.from('saved_items').upsert({
          'user_id': userId,
          'movie_id': movieId,
          'media_type': mediaType,
          'is_watched': false,
          'has_reminder': hasReminder,
          'created_at': DateTime.now()
              .toIso8601String(), // İlk ekleme tarihi için önemli olabilir
        }, onConflict: 'user_id, movie_id');
        print('DEBUG: Watchlist Upsert success.');
      } else {
        // Remove from Watchlist
        final hasReminder = existing != null
            ? (existing['has_reminder'] ?? false)
            : false;

        if (hasReminder) {
          // Reminder varsa satırı silme, sadece is_watched'ı null yap
          await _supabase
              .from('saved_items')
              .update({'is_watched': null})
              .match({'user_id': userId, 'movie_id': movieId});
        } else {
          // Reminder yoksa tamamen sil
          await _supabase
              .from('saved_items')
              .delete()
              .eq('user_id', userId)
              .eq('movie_id', movieId);
        }
        print('DEBUG: Watchlist Remove success.');
      }
    } catch (e) {
      print('DEBUG: Watchlist ERROR: $e');
      throw Exception('Listeye eklenirken hata oluştu: $e');
    }
  }

  /// Set the 'is_watched' status.
  Future<void> setWatched({
    required String userId,
    required int movieId,
    required String mediaType,
    required bool isWatched,
  }) async {
    try {
      final existing = await _supabase
          .from('saved_items')
          .select('has_reminder, created_at')
          .eq('user_id', userId)
          .eq('movie_id', movieId)
          .maybeSingle();

      await _supabase.from('saved_items').upsert({
        'user_id': userId,
        'movie_id': movieId,
        'media_type': mediaType,
        'is_watched': isWatched,
        if (existing != null && existing['has_reminder'] != null)
          'has_reminder': existing['has_reminder'],
        if (existing != null && existing['created_at'] != null)
          'created_at': existing['created_at'],
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id, movie_id');
    } catch (e) {
      throw Exception('Failed to set watched status: $e');
    }
  }

  /// Private helper to upsert movie details to the correct table
  Future<void> _upsertMovieDetails(Movie movie, String mediaType) async {
    try {
      final table = mediaType == 'movie' ? 'movies' : 'tv_shows';
      // data variable was unused, directly using properties to map to DB schema.

      final Map<String, dynamic> dbData = {
        'id': movie.id,
        'overview': movie.overview,
        'poster_path': movie.posterPath,
        'backdrop_path': movie.backdropPath,
        'vote_average': movie.voteAverage,
      };

      // Add Genres
      if (movie.genres != null) {
        dbData['genres'] = movie.genres;
      }

      // Add Runtime
      if (movie.runtime != null) {
        if (mediaType == 'movie') {
          dbData['runtime'] = movie.runtime;
        } else {
          // For TV shows, we might want to save it as 'episode_run_time' or if we added a 'runtime' column
          // Based on TmdbService, we seem to use 'runtime'.
          // If the DB column is strictly 'episode_run_time' (array) for TV, this might fail if we send int 'runtime'.
          // However, to be safe and consistent with TmdbService._updateLocalDbIfMissing, let's try 'runtime'.
          // If it fails, the catch block captures it.
          dbData['runtime'] = movie.runtime;
        }
      }

      if (mediaType == 'movie') {
        dbData['title'] = movie.title;
        dbData['release_date'] = movie.releaseDate;
      } else {
        dbData['name'] = movie.title; // Model stores name in title field
        dbData['first_air_date'] =
            movie.releaseDate; // Model stores date in releaseDate
      }

      await _supabase.from(table).upsert(dbData, onConflict: 'id');
      print('DEBUG: Movie details upserted to $table.');
    } catch (e) {
      print('WARNING: Failed to upsert movie details: $e');
    }
  }

  /// 4. User Activity Logging
  /// Logs specific actions with success/error status to 'user_activity' table.
  Future<void> logAction({
    required String actionType,
    required String details,
    required bool isSuccess,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final statusString = isSuccess ? 'SUCCESS' : 'ERROR';

    try {
      // Intentionally not awaiting to prevent blocking UI
      _supabase
          .from('user_activity')
          .insert({
            'user_id': user.id,
            'action_type': actionType,
            'details': details, // Just the context/input
            'status': statusString, // 'SUCCESS' or 'ERROR'
            'created_at': DateTime.now().toIso8601String(),
          })
          .then((_) {
            // Success callback (optional)
          })
          .catchError((error) {
            debugPrint('Error logging action: $error');
          });
    } catch (e) {
      debugPrint('Error initiating log action: $e');
    }
  }
}
