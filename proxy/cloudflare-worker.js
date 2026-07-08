const NEWS_API_KEY = '73d972d0317c46bb823f285bb1c969e8';
const NEWS_API_BASE = 'https://newsapi.org/v2';

export default {
  async fetch(request, env) {
    const apiKey = env.NEWS_API_KEY || NEWS_API_KEY;

    const url = new URL(request.url);
    const path = url.pathname;

    if (!path.startsWith('/v2/')) {
      return new Response('Not found', { status: 404 });
    }

    const targetUrl = new URL(NEWS_API_BASE + path.substring(3));
    url.searchParams.forEach((value, key) => {
      targetUrl.searchParams.set(key, value);
    });
    targetUrl.searchParams.set('apiKey', apiKey);

    const response = await fetch(targetUrl.toString(), {
      method: request.method,
      headers: {
        'Content-Type': 'application/json',
      },
    });

    const corsHeaders = {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type',
      'Access-Control-Max-Age': '86400',
    };

    if (request.method === 'OPTIONS') {
      return new Response(null, {
        headers: corsHeaders,
        status: 204,
      });
    }
    const body = await response.json();
    const headers = { ...corsHeaders };

    // Pass through relevant response headers
    for (const key of ['Content-Type', 'X-RateLimit-Remaining', 'X-RateLimit-Limit']) {
      const val = response.headers.get(key);
      if (val) headers[key] = val;
    }

    return new Response(JSON.stringify(body), {
      status: response.status,

      headers,
    });
  },
};
