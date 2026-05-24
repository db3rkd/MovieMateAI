
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })

  try {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    )

    const { id, mediaType } = await req.json()
    const tmdbApiKey = Deno.env.get('TMDB_API_KEY')

    if (!tmdbApiKey) {
      throw new Error("Server Configuration Error: TMDB_API_KEY missing")
    }

    if (!id || !mediaType) {
        throw new Error("Missing id or mediaType")
    }

    // 1. TMDB REQUEST
    let url = ''
    if (mediaType === 'movie') {
      url = `https://api.themoviedb.org/3/movie/${id}?api_key=${tmdbApiKey}&language=en-US`
    } else {
      url = `https://api.themoviedb.org/3/tv/${id}?api_key=${tmdbApiKey}&language=en-US`
    }

    console.log(`Fetching from TMDB: ${url}`)
    const tmdbResponse = await fetch(url)
    
    if (!tmdbResponse.ok) {
        const errText = await tmdbResponse.text()
        console.error("TMDB API Error:", errText)
        throw new Error("TMDB API Error: Failed to fetch details")
    }

    const item = await tmdbResponse.json()

    // 2. PREPARE DB DATA
    // Map common fields to match your Supabase schema
    const baseData = {
        id: item.id,
        overview: item.overview || '',
        poster_path: item.poster_path,
        backdrop_path: item.backdrop_path,
        vote_average: item.vote_average || 0,
        vote_count: item.vote_count || 0,
        genres: (item.genres || []).map((g: any) => g.name).join(', '),
        // status: item.status // Optional if your DB has it
    }

    let upsertData = {}
    let tableName = ''

    if (mediaType === 'movie') {
        tableName = 'movies'
        upsertData = {
            ...baseData,
            title: item.title,
            original_title: item.original_title,
            release_date: item.release_date,
        }
    } else {
        tableName = 'tv_shows'
        upsertData = {
            ...baseData,
            name: item.name,
            original_name: item.original_name,
            first_air_date: item.first_air_date,
            // TV specific fields can be added here if schema supports them
        }
    }

    // 3. UPSERT TO SUPABASE
    console.log(`Upserting to ${tableName}...`)
    const { error: upsertError } = await supabase
        .from(tableName)
        .upsert(upsertData, { onConflict: 'id' })

    if (upsertError) {
        console.error(`DB Upsert Error (${tableName}):`, upsertError)
        // We continue even if upsert fails, to at least return data to user
    }

    // 4. RETURN DATA
    // Return the raw TMDB data (or mapped data if preferred, but raw allows client to handle it)
    // The client uses Movie.fromJson which expects 'title'/'name' etc.
    return new Response(JSON.stringify(item), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })

  } catch (error) {
    console.error("Function Error:", error)
    return new Response(JSON.stringify({ error: error.message }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 400,
    })
  }
})
