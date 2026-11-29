/**
 * Cloudflare Worker for public digital business cards.
 * Bind a Cloudflare KV namespace as CARDS and configure ADMIN_TOKEN as a secret.
 * Routes: POST /api/cards/:id (publish/update), GET /c/:id (public HTML), DELETE /api/cards/:id.
 */
const headers = { 'content-type': 'application/json; charset=utf-8', 'access-control-allow-origin': '*', 'access-control-allow-methods': 'GET,POST,DELETE,OPTIONS', 'access-control-allow-headers': 'content-type,authorization' };
const esc = (v = '') => String(v).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const json = (data, status = 200) => new Response(JSON.stringify(data), { status, headers });
const fields = ['firstName','lastName','company','position','phone','email','website','address','bio','telegram','instagram','whatsapp','linkedin','facebook','tiktok','youtube','xTwitter','vk','accent','template'];
const safeUrl = value => {
  if (!value) return '';
  const candidate = /^https?:\/\//i.test(String(value).trim()) ? String(value).trim() : `https://${String(value).trim()}`;
  try { const parsed = new URL(candidate); return ['http:', 'https:'].includes(parsed.protocol) ? parsed.href : ''; } catch { return ''; }
};
function render(c) {
  const name = [c.firstName, c.lastName].filter(Boolean).join(' ') || c.company || 'Digital business card';
  const social = [['Telegram', c.telegram, v => /^https?:\/\//i.test(v) ? safeUrl(v) : `https://t.me/${encodeURIComponent(v.replace(/^@/, ''))}`], ['Instagram', c.instagram, v => /^https?:\/\//i.test(v) ? safeUrl(v) : `https://instagram.com/${encodeURIComponent(v.replace(/^@/, ''))}`], ['WhatsApp', c.whatsapp, v => { const digits = v.replace(/\D/g, ''); return digits ? `https://wa.me/${digits}` : ''; }], ['LinkedIn', c.linkedin, safeUrl], ['Facebook', c.facebook, safeUrl], ['TikTok', c.tiktok, safeUrl], ['YouTube', c.youtube, safeUrl], ['X', c.xTwitter, safeUrl], ['VK', c.vk, safeUrl]];
  const links = [];
  if (c.phone) links.push(`<a href="tel:${esc(String(c.phone).replace(/[^+0-9(). -]/g, ''))}">Call</a>`);
  if (c.email && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(c.email)) links.push(`<a href="mailto:${esc(c.email)}">Email</a>`);
  const website = safeUrl(c.website);
  if (website) links.push(`<a href="${esc(website)}" rel="noopener noreferrer">Website</a>`);
  for (const [label, value, url] of social) if (value) { const target = url(String(value).trim()); if (target) links.push(`<a href="${esc(target)}" rel="noopener noreferrer">${label}</a>`); }
  const accent = /^#[0-9a-f]{6}$/i.test(c.accent || '') ? c.accent : '#7c8cff';
  return `<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="description" content="${esc(c.position || c.company || 'Contact card')}"><title>${esc(name)} — Digital card</title><style>*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;padding:24px;background:#0b1020;color:#f5f7ff;font:16px system-ui}.card{width:min(100%,520px);padding:32px;border-radius:28px;background:linear-gradient(145deg,#202b49,#141b2e);border:1px solid #34415f;box-shadow:0 24px 80px #0008}.avatar{width:76px;height:76px;border-radius:24px;background:${accent};display:grid;place-items:center;color:#101526;font-weight:800;font-size:24px}.name{font-size:30px;font-weight:800;margin:22px 0 4px}.muted{color:#b7c1d9}.bio{line-height:1.6;margin:22px 0}.links{display:flex;flex-wrap:wrap;gap:10px}.links a{padding:12px 16px;border-radius:14px;background:${accent};color:#101526;text-decoration:none;font-weight:700}.details{line-height:1.8;margin-top:20px;color:#dce3f5}</style><body><main class="card"><div class="avatar">${esc(name.split(/\s+/).slice(0,2).map(x=>x[0]||'').join('').toUpperCase())}</div><div class="name">${esc(name)}</div><div class="muted">${esc([c.position,c.company].filter(Boolean).join(' · '))}</div><p class="bio">${esc(c.bio || '')}</p><nav class="links">${links.join('')}</nav><div class="details">${c.phone ? `Phone: ${esc(c.phone)}<br>` : ''}${c.email ? `Email: ${esc(c.email)}<br>` : ''}${c.address ? esc(c.address) : ''}</div></main></body></html>`;
}
export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') return new Response(null, { headers });
    const url = new URL(request.url);
    const publicMatch = url.pathname.match(/^\/c\/([a-zA-Z0-9_-]{1,80})$/);
    if (request.method === 'GET' && publicMatch) {
      const card = await env.CARDS.get(publicMatch[1], 'json');
      return card ? new Response(render(card), { headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'public, max-age=60', 'x-content-type-options': 'nosniff', 'referrer-policy': 'no-referrer', 'content-security-policy': "default-src 'none'; style-src 'unsafe-inline'; img-src data: https:; base-uri 'none'; form-action 'none'; frame-ancestors 'none'" } }) : new Response('Card not found', { status: 404, headers: { 'content-type': 'text/plain; charset=utf-8', 'x-content-type-options': 'nosniff' } });
    }
    const apiMatch = url.pathname.match(/^\/api\/cards\/([a-zA-Z0-9_-]{1,80})$/);
    if (apiMatch && ['POST','DELETE'].includes(request.method)) {
      if (!env.ADMIN_TOKEN || request.headers.get('authorization') !== `Bearer ${env.ADMIN_TOKEN}`) return json({ error: 'unauthorized' }, 401);
      const id = apiMatch[1];
      if (request.method === 'DELETE') { await env.CARDS.delete(id); return json({ ok: true }); }
      const declaredLength = Number(request.headers.get('content-length') || 0);
      if (declaredLength > 32768) return json({ error: 'payload_too_large' }, 413);
      let body; try { body = await request.json(); } catch { return json({ error: 'invalid_json' }, 400); }
      if (!body || typeof body !== 'object' || Array.isArray(body)) return json({ error: 'invalid_payload' }, 400);
      const card = {};
      for (const key of fields) if (body[key] !== undefined && ['string','number','boolean'].includes(typeof body[key])) card[key] = String(body[key]).slice(0, key === 'bio' ? 2000 : 500);
      await env.CARDS.put(id, JSON.stringify(card));
      return json({ ok: true, url: `${url.origin}/c/${id}` });
    }
    return json({ error: 'not_found' }, 404);
  }
};
