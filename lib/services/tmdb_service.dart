import 'package:supabase_flutter/supabase_flutter.dart';

class TmdbService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch movie details
  /// Fetch movie details (GÜNCELLENDİ: Boş özet kontrolü eklendi)
  /// Fetch movie details (GÜNCELLENMİŞ VERSİYON)
  Future<Map<String, dynamic>?> getMovieDetails(int id) async {
    try {
      Map<String, dynamic>? rawData;
      bool fetchFromApi = true;

      // 1. Local DB Kontrolü
      final localData = await _supabase
          .from('movies')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (localData != null) {
        // 🔥 KRİTİK KONTROL: Veri var AMA özet dolu mu?
        if (localData['overview'] != null &&
            localData['overview'].toString().trim().isNotEmpty) {
          rawData = localData;
          fetchFromApi = false;
          // Log kirliliği olmasın diye kapalı tutabilirsin
          // print('✅ Movie ($id) found locally with valid overview.');
        } else {
          // Veritabanında kayıt var ama içi boş (Zehirli Cache), API'ye git!
          print(
            '⚠️ Movie ($id) found locally but OVERVIEW IS MISSING. Fetching from API...',
          );
        }
      }

      // 2. Edge Function (Lokalde yoksa VEYA lokaldeki bozuksa burası çalışır)
      if (fetchFromApi) {
        print('🌍 Fetching Movie ($id) from Edge Function...');

        final response = await _supabase.functions.invoke(
          'get-tmdb-details', // Edge Function isminin doğru olduğundan emin ol
          body: {'id': id, 'mediaType': 'movie'},
        );

        if (response.status == 200 && response.data != null) {
          rawData = response.data as Map<String, dynamic>;

          // 🔥 ÖNEMLİ: Taze veriyi aldık, hemen bozuk olan local DB'yi tamir edelim
          if (rawData != null) {
            await _updateLocalDbIfMissing(rawData, 'movies');
          }
        }
      }

      return rawData;
    } catch (e) {
      print('Error fetching movie details for ID $id: $e');
      return null;
    }
  }

  // Eğer class içinde yoksa bu yardımcı fonksiyonu da en alta ekle:
  Future<void> _updateLocalDbIfMissing(
    Map<String, dynamic> data,
    String table,
  ) async {
    try {
      // Extract genres to string
      String? genresStr;
      if (data['genres'] != null) {
        if (data['genres'] is String) {
          genresStr = data['genres'];
        } else if (data['genres'] is List) {
          final list = data['genres'] as List;
          if (list.isNotEmpty && list.first is Map) {
            genresStr = list.map((g) => g['name'].toString()).join(', ');
          } else {
            genresStr = list.join(', ');
          }
        }
      }

      // Sadece eksik olabilecek kritik verileri güncelliyoruz
      final Map<String, dynamic> updates = {
        'overview': data['overview'],
        'poster_path':
            data['poster_path'], // Poster değişmişse o da güncellensin
        'vote_average': data['vote_average'],
        'runtime': data['runtime'],
        // Eğer yönetmen/oyuncu sütunlarını DB'ye eklediysen onları da buraya ekle
      };

      if (genresStr != null) {
        updates['genres'] = genresStr;
      }

      await _supabase.from(table).update(updates).eq('id', data['id']);

      print('💾 Local DB ($table) repaired/updated for ID: ${data['id']}');
    } catch (e) {
      print("Local DB update error (silent): $e");
    }
  }

  // ... (getTVDetails ve diğer fonksiyonların aynen kalıyor) ...

  /// Helper to silent update local DB (Daha önce eklemediysen bunu da ekle)

  /// Fetch TV show details (DÜZELTİLDİ: Artık veriyi normalize ediyor)
  Future<Map<String, dynamic>?> getTVDetails(int id) async {
    try {
      Map<String, dynamic>? rawData;
      bool fetchFromApi = true;

      // 1. Local DB Kontrolü
      final localData = await _supabase
          .from('tv_shows')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (localData != null) {
        // 🔥 KRİTİK KONTROL: Veri var ama içi dolu mu?
        // Eğer overview (özet) varsa ve boş değilse API'ye gitme.
        if (localData['overview'] != null &&
            localData['overview'].toString().trim().isNotEmpty) {
          rawData = localData;
          fetchFromApi = false;
          print('✅ TV Show ($id) found locally with data.');
        } else {
          print(
            '⚠️ TV Show ($id) found locally but OVERVIEW IS MISSING. Fetching from API...',
          );
        }
      }

      // 2. Edge Function (Eğer lokalde yoksa VEYA lokaldeki eksikse)
      if (fetchFromApi) {
        final response = await _supabase.functions.invoke(
          'get-tmdb-details', // 'get-tmdb-details' veya fonksiyon isminiz neyse
          body: {'id': id, 'mediaType': 'tv'},
        );

        if (response.status == 200 && response.data != null) {
          rawData = response.data as Map<String, dynamic>;

          // API'den taze veri gelmişken, local DB'yi de güncelleyelim ki bir dahakine sormasın
          // (Opsiyonel ama önerilir)
          _updateLocalDbIfMissing(rawData, 'tv_shows');
        }
      }

      if (rawData != null) {
        return _normalizeTVData(rawData);
      }

      return null;
    } catch (e) {
      print('Error fetching TV details for ID $id: $e');
      return null;
    }
  }

  // ... _normalizeTVData fonksiyonun aynen kalacak ...

  // Basit bir yardımcı fonksiyon (Local DB'yi tamir etmek için)

  /// 🛠️ YARDIMCI FONKSİYON: TV Verisini Standartlaştırma
  /// Bu fonksiyon sayesinde 'name' -> 'title' olur, 'episode_run_time' -> 'runtime' olur.
  Map<String, dynamic> _normalizeTVData(Map<String, dynamic> data) {
    // Orijinal veriyi bozmamak için kopyasını alalım
    final normalized = Map<String, dynamic>.from(data);

    // 1. Title Eşleşmesi
    if (!normalized.containsKey('title') && normalized.containsKey('name')) {
      normalized['title'] = normalized['name'];
    }

    // 2. Tarih Eşleşmesi
    if (!normalized.containsKey('release_date') &&
        normalized.containsKey('first_air_date')) {
      normalized['release_date'] = normalized['first_air_date'];
    }

    // 3. Süre (Runtime) Eşleşmesi
    // Dizilerde süre [45, 50] gibi liste gelir, biz ilkini alıp 'runtime' yapacağız.
    if (!normalized.containsKey('runtime')) {
      if (normalized['episode_run_time'] is List &&
          (normalized['episode_run_time'] as List).isNotEmpty) {
        normalized['runtime'] =
            normalized['episode_run_time'][0]; // İlk bölüm süresi
      } else if (normalized['episode_run_time'] is num) {
        // Veritabanında bazen direkt sayı olarak saklanmış olabilir
        normalized['runtime'] = normalized['episode_run_time'];
      } else {
        normalized['runtime'] = 0;
      }
    }

    // 4. Medya Tipi Garantisi
    normalized['media_type'] = 'tv';

    return normalized;
  }
}
