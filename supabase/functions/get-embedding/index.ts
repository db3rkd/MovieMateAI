import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { text } = await req.json()

    if (!text) {
      throw new Error("Missing 'text' in request body.")
    }

    const hfToken = Deno.env.get('HUGGING_FACE_TOKEN')
    if (!hfToken) {
      throw new Error("Server Configuration Error: HUGGING_FACE_TOKEN missing")
    }

    const modelUrl = "https://router.huggingface.co/hf-inference/models/BAAI/bge-small-en-v1.5"

    const response = await fetch(modelUrl, {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${hfToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        "inputs": text,
        "options": { "wait_for_model": true },
      }),
    })

    if (!response.ok) {
      const errorText = await response.text()
      console.error("Hugging Face API Error:", errorText)
      throw new Error(`Hugging Face API Error: ${errorText}`)
    }

    const data = await response.json()
    
    return new Response(JSON.stringify(data), {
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
