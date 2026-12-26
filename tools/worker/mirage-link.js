// Cloudflare Worker لربط اللعبة (غير منشور). السر يوضع في Worker secrets باسم MIRAGE_LINK_KEY فقط.
const enc = new TextEncoder();
const hex = (b) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
const unhex = (s) => new Uint8Array((s.match(/../g) || []).map((x) => parseInt(x, 16)));

export default {
  async fetch(req, env) {
    const path = new URL(req.url).pathname;
    const ts = req.headers.get("x-ts") || "";
    const nonce = req.headers.get("x-nonce") || "";
    const sig = req.headers.get("x-sig") || "";
    const deny = () => new Response("", { status: 401 });
    if (req.method !== "GET" || path !== "/v1/missions" || !env.MIRAGE_LINK_KEY) return deny();
    if (!/^\d{10}$/.test(ts) || Math.abs(Date.now() / 1000 - Number(ts)) > 120) return deny();
    if (!/^[0-9a-f]{24}$/.test(nonce) || !/^[0-9a-f]{64}$/.test(sig)) return deny();
    const key = await crypto.subtle.importKey("raw", enc.encode(env.MIRAGE_LINK_KEY), { name: "HMAC", hash: "SHA-256" }, false, ["sign", "verify"]);
    if (!(await crypto.subtle.verify("HMAC", key, unhex(sig), enc.encode(`GET ${path} ${ts} ${nonce}`)))) return deny();
    const body = JSON.stringify({ missions: [] });
    const out = hex(await crypto.subtle.sign("HMAC", key, enc.encode(`${nonce} ${body}`)));
    return new Response(body, { headers: { "content-type": "application/json", "x-sig": out, "cache-control": "no-store" } });
  },
};
