import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })

  const processUpcoming = async () => {
    try {
        console.log(`🚀 Arka plan işlemi başladı (${GLOBAL_MEDIA_TYPE.toUpperCase()} - Geniş Dil Paketi)...`);
        
        const supabase = createClient(
            Deno.env.get('SUPABASE_URL') ?? '',
            Deno.env.get('SERVICE_ROLE_KEY') ?? Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
        )

        const tmdbApiKey = Deno.env.get('TMDB_API_KEY')
        
        // --- TARİH AYARLARI ---
        const todayDate = new Date();
        const tomorrowDate = new Date(todayDate);
        tomorrowDate.setDate(tomorrowDate.getDate() + 1); 
        const startDate = tomorrowDate.toISOString().split('T')[0];

        const maxFutureDate = new Date(todayDate);
        maxFutureDate.setMonth(maxFutureDate.getMonth() + 3);
        const endDate = maxFutureDate.toISOString().split('T')[0];

        // --- GÜNCELLENMİŞ DİL STRATEJİSİ ---
        // Portekizce ve Çince eklendi. Sayfa sayıları dengelendi.
        const strategy = [
            { lang: "en", pages: 3, name: "İngilizce (Global)" },
            { lang: "tr", pages: 3, name: "Türkçe (Yerel - Garanti)" },
            { lang: "ko", pages: 2, name: "Korece (K-Drama)" },
            { lang: "ja", pages: 2, name: "Japonca (Anime)" },
            { lang: "pt", pages: 2, name: "Portekizce (Brezilya/Portekiz)" }, // YENİ
            { lang: "zh", pages: 2, name: "Çince (Asya)" },                   // YENİ
            { lang: "es|fr|it|de", pages: 5, name: "Avrupa (Esp/Fr/It/Alm)" },
            { lang: "hi", pages: 2, name: "Hint" }
        ];

        const apiMinPopularity = 1.0; 
        let allResults: any[] = []

        // --- 1. DÖNGÜ: DİL GRUPLARINA GÖRE ÇEKİM ---
        for (const group of strategy) {
            console.log(`🌍 Çekiliyor: ${group.name} (${group.lang}) - ${group.pages} Sayfa`);
            
            for (let page = 1; page <= group.pages; page++) {
                if (allResults.length > 0) await sleep(150); // Rate Limit koruması

                let url = '';
                
                // --- TV SERIES vs MOVIE AYRIMI BURADA YAPILIYOR ---
                if (GLOBAL_MEDIA_TYPE === 'movie') {
                    // FİLMLER İÇİN URL
                    url = `https://api.themoviedb.org/3/discover/movie?api_key=${tmdbApiKey}&language=en-US&sort_by=popularity.desc&primary_release_date.gte=${startDate}&primary_release_date.lte=${endDate}&with_release_type=2|3&popularity.gte=${apiMinPopularity}&with_original_language=${group.lang}&include_adult=false&include_video=false&page=${page}`
                } else {
                    // DİZİLER (TV) İÇİN URL
                    // Dizilerde 'release_date' yerine 'first_air_date' kullanılır.
                    const excludeGenres = "10763,10764,10767,10766"; // Haberler, Talk Show vb. hariç
                    url = `https://api.themoviedb.org/3/discover/tv?api_key=${tmdbApiKey}&language=en-US&sort_by=popularity.desc&first_air_date.gte=${startDate}&first_air_date.lte=${endDate}&popularity.gte=${apiMinPopularity}&without_genres=${excludeGenres}&with_original_language=${group.lang}&include_null_first_air_dates=false&page=${page}`
                }

                try {
                    const res = await fetch(url);
                    if (res.ok) {
                        const json = await res.json();
                        if (json.results) {
                            allResults = [...allResults, ...json.results];
                        }
                    } else {
                        console.error(`TMDB Hatası (${group.lang}): ${res.status}`);
                    }
                } catch (err) { console.error(`Fetch Hatası (${group.lang}):`, err); }
            }
        }

        // --- 2. TEMİZLİK & UNIQUE ---
        const results = allResults.filter((item: any) => {
            const releaseDate = GLOBAL_MEDIA_TYPE === 'movie' ? item.release_date : item.first_air_date
            const isFuture = releaseDate && releaseDate >= startDate;
            const hasPoster = item.poster_path !== null && item.poster_path !== "";
            return isFuture && hasPoster;
        })
        
        let uniqueResults = Array.from(new Map(results.map((item:any) => [item.id, item])).values())
        console.log(`📦 Toplam ${uniqueResults.length} içerik bulundu. Platform taraması başlıyor...`);

        // --- 3. PROVIDER TARAMASI (US FALLBACK İLE) ---
        const enrichedResults = [];
        let counter = 0;
        
        for (const item of uniqueResults) {
            counter++;
            if (counter % 10 === 0) await sleep(100);

            let providers = null;
            try {
                const typePath = GLOBAL_MEDIA_TYPE === 'movie' ? 'movie' : 'tv';
                const pUrl = `https://api.themoviedb.org/3/${typePath}/${item.id}/watch/providers?api_key=${tmdbApiKey}`;
                
                const pRes = await fetch(pUrl);
                if (pRes.ok) {
                    const pJson = await pRes.json();
                    
                    // Önce TR, yoksa US
                    let targetRegion = pJson.results?.TR;
                    if (!targetRegion) targetRegion = pJson.results?.US;

                    if (targetRegion) {
                        const flatrate = targetRegion.flatrate || [];
                        const buy = targetRegion.buy || [];
                        
                        if (flatrate.length > 0 || buy.length > 0) {
                             providers = {
                                link: targetRegion.link,
                                flatrate: flatrate.map((p:any) => ({ name: p.provider_name, logo: p.logo_path })),
                                buy: buy.map((p:any) => ({ name: p.provider_name, logo: p.logo_path }))
                            };
                        }
                    }
                }
            } catch (e) { console.log(`Provider Error ID ${item.id}`); }

            enrichedResults.push({
                ...item,
                providers_data: providers
            });
        }

        // --- 4. FORMATLAMA & KAYIT ---
        const cacheFormattedData = enrichedResults.map((item: any) => ({
            id: item.id,
            title: GLOBAL_MEDIA_TYPE === 'movie' ? item.title : item.name,
            overview: item.overview || '',
            poster_path: item.poster_path,
            release_date: GLOBAL_MEDIA_TYPE === 'movie' ? item.release_date : item.first_air_date,
            genre_ids: item.genre_ids,
            media_type: GLOBAL_MEDIA_TYPE,
            original_language: item.original_language,
            providers: item.providers_data, 
            created_at: new Date().toISOString(),
        }))

        // Ana tablo için veri
        const mainTableData = enrichedResults.map((item: any) => {
             const baseData = {
                id: item.id,
                overview: item.overview || '',
                poster_path: item.poster_path,
                backdrop_path: item.backdrop_path,
                vote_average: item.vote_average || 0,
                vote_count: item.vote_count || 0,
                original_language: item.original_language,
                genres: "", tags: "" 
            }
            if (GLOBAL_MEDIA_TYPE === 'movie') {
                return { ...baseData, title: item.title, original_title: item.original_title, release_date: item.release_date }
            } else {
                return { ...baseData, name: item.name, original_name: item.original_name, first_air_date: item.first_air_date }
            }
        });

        console.log("💾 Veritabanına yazılıyor...");
        
        if (cacheFormattedData.length > 0) {
            await supabase.from('upcoming_cache').delete().eq('media_type', GLOBAL_MEDIA_TYPE)
            
            const chunkSize = 100; 
            for (let i = 0; i < cacheFormattedData.length; i += chunkSize) {
                const chunk = cacheFormattedData.slice(i, i + chunkSize);
                await supabase.from('upcoming_cache').insert(chunk);
            }
            
            // Ana Tabloyu da güncelle (Movies/TV Shows)
            const targetTable = GLOBAL_MEDIA_TYPE === 'movie' ? 'movies' : 'tv_shows';
            for (let i = 0; i < mainTableData.length; i += chunkSize) {
                 const chunk = mainTableData.slice(i, i + chunkSize);
                 await supabase.from(targetTable).upsert(chunk, { onConflict: 'id' }).select().limit(1);
            }
        }
        
        console.log("✅ İşlem Tamamlandı (Pt/Zh/Tv Dahil).");

    } catch (error) {
        console.error("❌ Kritik Hata:", error.message);
    }
  }

  // --- TRAFFIC COP ---
  try {
    let reqBody = {};
    try { reqBody = await req.json(); } catch(e) {}
    // Global değişkeni ayarla. Cron job 'mediaType' parametresi göndermeli.
    globalThis.GLOBAL_MEDIA_TYPE = reqBody.mediaType || 'movie';

    EdgeRuntime.waitUntil(processUpcoming());

    return new Response(JSON.stringify({ message: `Job started for ${GLOBAL_MEDIA_TYPE}` }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 200,
    })

  } catch (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 400,
    })
  }
})

declare global { var GLOBAL_MEDIA_TYPE: string; }