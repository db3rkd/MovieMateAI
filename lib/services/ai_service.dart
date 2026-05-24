import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:translator/translator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AIService {
  // Hugging Face token ve Model URL artık Supabase Edge Functions içerisinde (get-embedding).

  final _translator = GoogleTranslator();
  final _supabase = Supabase.instance.client;

  /// Hem Film hem Dizi aramasını yöneten tek fonksiyon
  /// [isMovie] = true ise Film, false ise Dizi arar.
  Future<List<Map<String, dynamic>>> searchByVibe(
    String userQuery, {
    required bool isMovie,
  }) async {
    try {
      if (userQuery.trim().isEmpty) return [];

      print("🤖 AI Servisi Tetiklendi. Mod: ${isMovie ? 'Film' : 'Dizi'}");

      // 1. ÇEVİRİ (Her dili İngilizceye çevirir)
      var translation = await _translator.translate(userQuery, to: 'en');
      String englishQuery = translation.text;
      print("🌍 Çevrilen Metin: $englishQuery");

      // 2. VEKTÖR OLUŞTURMA (Hugging Face)
      List<double> vector = await _getEmbedding(englishQuery);

      if (vector.isEmpty) {
        throw "Vektör oluşturulamadı.";
      }

      // 3. DATABASE ARAMASI (Supabase RPC)
      // isMovie true ise 'movies', false ise 'tv_shows' fonksiyonunu çağırır.
      final rpcName = isMovie
          ? 'get_similar_movies_by_vibe'
          : 'search_tv_shows_by_vibe';

      // NOT: Filmler için 'get_similar_movies' fonksiyonunu kullanıyorduk ama
      // Vibe Search için ID gerekmediğinden, parametreleri uydurmamız gerekebilir.
      // EĞER Vibe Search için ayrı fonksiyon yazmadıysak,
      // Filmler için de 'search_tv_shows_by_vibe' mantığında bir 'search_movies_by_vibe'
      // fonksiyonu olması en sağlıklısıdır.
      // Şimdilik daha önce oluşturduğumuz ve çalıştığından emin olduğumuz fonksiyonları çağırıyoruz.

      // Düzeltme: Seninle SQL tarafında 'search_tv_shows_by_vibe' oluşturduk.
      // Filmler için de benzer bir 'search_movies_by_vibe' oluşturmadıysak,
      // aşağıda vereceğim SQL kodunu çalıştırıp oluşturman gerekebilir.
      // Şimdilik var olduğunu varsayarak yazıyorum:

      final usedRpcName = isMovie
          ? 'search_movies_by_vibe'
          : 'search_tv_shows_by_vibe';

      final List<dynamic> response = await _supabase.rpc(
        usedRpcName,
        params: {
          'query_embedding': vector,
          'match_threshold': 0.45, // Benzerlik hassasiyeti
          'match_count': 20, // Getirilecek sonuç sayısı
        },
      );

      print("✅ ${response.length} sonuç bulundu.");
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print("❌ AI Service Hatası: $e");
      return [];
    }
  }

  /// Hugging Face API ile metni vektöre çevirir (Edge Function Üzerinden)
  Future<List<double>> _getEmbedding(String text) async {
    try {
      final response = await _supabase.functions.invoke(
        'get-embedding',
        body: {'text': text},
      );

      if (response.status == 200 && response.data != null) {
        var data = response.data;
        // Hugging Face bazen [[...]] bazen [...] döner, kontrol edelim:
        if (data is List && data.isNotEmpty) {
          var vectorData = (data[0] is List) ? data[0] : data;
          return List<double>.from(vectorData);
        }
      } else {
        print("⚠️ API RESPONSE: ${response.data}");
      }
      return [];
    } catch (e) {
      print("🛑 DETAILED ERROR: $e");
      return [];
    }
  }

  /// ID'ye göre benzer filmleri getirir (Movie Detail için)
  Future<List<Map<String, dynamic>>> getSimilarMoviesById(int movieId) async {
    try {
      print("🎬 Film ID'ye göre benzerleri aranıyor: $movieId");

      final List<dynamic> response = await _supabase.rpc(
        'get_similar_movies',
        params: {
          'movie_id': movieId,
          'match_threshold': 0.50,
          'match_count': 10,
        },
      );

      print("✅ ${response.length} benzer film bulundu.");
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print("❌ Benzer Filmler Hatası: $e");
      return [];
    }
  }

  /// ID'ye göre benzer dizileri getirir
  Future<List<Map<String, dynamic>>> getSimilarTVShowsById(int tvId) async {
    try {
      print("📺 Dizi ID'ye göre benzerleri aranıyor: $tvId");

      final List<dynamic> response = await _supabase.rpc(
        'get_similar_tv_shows',
        params: {'show_id': tvId, 'match_threshold': 0.60, 'match_count': 10},
      );

      print("✅ ${response.length} benzer dizi bulundu.");
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print("❌ Benzer Diziler Hatası: $e");
      return [];
    }
  }
}
