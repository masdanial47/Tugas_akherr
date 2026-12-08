export default {
  async fetch(request, env) {
    const url = new URL(request.url)
    const corsHeaders = {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type'
    }

    if (request.method === 'OPTIONS') {
      return new Response(null, { headers: corsHeaders })
    }

    if (url.pathname === '/api/comics') {
      const genre = (url.searchParams.get('genre') || '').trim()
      const q = (url.searchParams.get('q') || '').trim().toLowerCase()

      let sql = 'SELECT id, title, genre, price, image, is_popular FROM comics WHERE 1=1'
      const params = []

      if (genre && genre !== 'Semua') {
        sql += ' AND LOWER(genre) = LOWER(?)'
        params.push(genre)
      }

      if (q) {
        sql += ' AND (LOWER(title) LIKE ? OR LOWER(genre) LIKE ?)'
        params.push(`%${q}%`, `%${q}%`)
      }

      sql += ' ORDER BY id ASC'

      const { results } = await env.Toko_komik.prepare(sql).bind(...params).all()

      return Response.json(results, {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      })
    }

    return new Response('Not Found', { status: 404, headers: corsHeaders })
  }
}