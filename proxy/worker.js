// OmniChat proxy for Cloudflare Workers.
// Keeps your AI provider API key on the server, so it never ships in the app.
//
// Deploy:
//   npm create cloudflare@latest omnichat-proxy   (choose "Hello World" Worker)
//   replace src/index.js with this file
//   npx wrangler secret put UPSTREAM_KEY        # your OpenAI / Anthropic / Gemini key
//   npx wrangler secret put APP_TOKEN           # a long random string; the app sends it
//   npx wrangler deploy
//
// Then in Flutter:
//   OpenAIProvider(
//     baseUrl: 'https://omnichat-proxy.<you>.workers.dev/v1',
//     headers: {'x-app-token': '<APP_TOKEN>'},
//   )
//
// Settings (wrangler.toml [vars] or secrets):
//   UPSTREAM         Provider base URL (default https://api.openai.com):
//                      https://api.openai.com                    -> OpenAIProvider
//                      https://api.anthropic.com                 -> AnthropicProvider
//                      https://generativelanguage.googleapis.com -> GeminiProvider
//   UPSTREAM_KEY     Provider API key (required, secret).
//   APP_TOKEN        Shared token the app sends in x-app-token (required, secret).
//   ALLOWED_MODELS   Optional comma list, e.g. "gpt-4o-mini,gpt-4o". Other models get 403.
//   ALLOWED_ORIGINS  Optional comma list of web origins allowed to call the proxy,
//                    e.g. "https://myapp.com". Unset allows any origin (mobile apps
//                    send no origin).
//   MAX_BODY_BYTES   Optional request size limit (default 32 MB, enough for a 20 MB file).
//
// Security notes: only the chat-streaming endpoint of the provider is reachable,
// only the headers the provider needs are forwarded, and the app token is
// compared in constant time. APP_TOKEN can still be extracted from a shipped
// app, so for public apps also add rate limiting (Cloudflare WAF rate limiting
// rules) or per-user auth in front of this worker.

const ROUTES = {
  openai: /^\/v1\/chat\/completions$/,
  anthropic: /^\/v1\/messages$/,
  gemini: /^\/v1beta\/models\/([\w.-]+):streamGenerateContent$/,
};
const FORWARDED_HEADERS = ['content-type', 'accept', 'anthropic-version', 'anthropic-beta'];

export default {
  async fetch(request, env) {
    const cors = corsHeaders(request, env);
    if (!cors) return new Response('Origin not allowed', { status: 403 });
    const reply = (body, status) => new Response(body, { status, headers: cors });

    if (request.method === 'OPTIONS') return new Response(null, { headers: cors });
    if (request.method !== 'POST') return reply('Method not allowed', 405);
    if (!env.APP_TOKEN || !env.UPSTREAM_KEY) {
      return reply('Proxy not configured: set APP_TOKEN and UPSTREAM_KEY', 500);
    }
    if (!safeEqual(request.headers.get('x-app-token') || '', env.APP_TOKEN)) {
      return reply('Unauthorized', 401);
    }

    const upstream = (env.UPSTREAM || 'https://api.openai.com').replace(/\/+$/, '');
    const kind = upstream.includes('anthropic')
      ? 'anthropic'
      : upstream.includes('googleapis') ? 'gemini' : 'openai';
    const url = new URL(request.url);
    const route = url.pathname.match(ROUTES[kind]);
    if (!route) return reply('Not found', 404);

    const limit = Number(env.MAX_BODY_BYTES) || 32 * 1024 * 1024;
    if (Number(request.headers.get('content-length') || 0) > limit) {
      return reply('Request too large', 413);
    }
    const body = await request.arrayBuffer();
    if (body.byteLength > limit) return reply('Request too large', 413);

    if (env.ALLOWED_MODELS) {
      const allowed = env.ALLOWED_MODELS.split(',').map((m) => m.trim());
      let model = route[1];
      if (kind !== 'gemini') {
        try {
          model = JSON.parse(new TextDecoder().decode(body)).model;
        } catch {
          return reply('Invalid JSON', 400);
        }
      }
      if (!allowed.includes(model)) return reply('Model not allowed', 403);
    }

    const headers = new Headers();
    for (const name of FORWARDED_HEADERS) {
      const value = request.headers.get(name);
      if (value) headers.set(name, value);
    }
    if (kind === 'anthropic') headers.set('x-api-key', env.UPSTREAM_KEY);
    else if (kind === 'gemini') headers.set('x-goog-api-key', env.UPSTREAM_KEY);
    else headers.set('authorization', `Bearer ${env.UPSTREAM_KEY}`);

    // Only the query Gemini needs; never forward a caller-supplied key.
    const query = kind === 'gemini' ? '?alt=sse' : '';
    const response = await fetch(upstream + url.pathname + query, {
      method: 'POST',
      headers,
      body,
    });

    // Stream the reply straight through, without upstream cookies.
    const out = new Headers(cors);
    for (const name of ['content-type', 'cache-control']) {
      const value = response.headers.get(name);
      if (value) out.set(name, value);
    }
    return new Response(response.body, { status: response.status, headers: out });
  },
};

function corsHeaders(request, env) {
  const origin = request.headers.get('origin');
  let allow = '*';
  if (env.ALLOWED_ORIGINS && origin) {
    const allowed = env.ALLOWED_ORIGINS.split(',').map((o) => o.trim());
    if (!allowed.includes(origin)) return null;
    allow = origin;
  }
  return {
    'access-control-allow-origin': allow,
    'access-control-allow-methods': 'POST, OPTIONS',
    'access-control-allow-headers':
      'content-type, accept, x-app-token, anthropic-version, anthropic-beta',
    vary: 'origin',
  };
}

// Compares two strings in constant time, so the token can't be guessed by timing.
function safeEqual(a, b) {
  const x = new TextEncoder().encode(a);
  const y = new TextEncoder().encode(b);
  let diff = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) {
    diff |= (x[i] ?? 0) ^ (y[i] ?? 0);
  }
  return diff === 0;
}
