// Optional Cloudflare Worker. Use a school-owned hostname. Do not expose
// the signing secret in browser code or a client configuration.
const origin = "https://baghdadia-school-2slt.onrender.com";
export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    const ip = request.headers.get("CF-Connecting-IP");
    if (
      !ip ||
      !env.ORIGIN_SECRET ||
      env.ORIGIN_SECRET.length < 32 ||
      url.origin !== env.PUBLIC_ORIGIN
    )
      return new Response(null, { status: 403 });
    const method = request.method;
    const api = url.pathname.startsWith("/api/");
    if (
      api
        ? method !== "POST" || !/^\/api\/[a-zA-Z]+$/.test(url.pathname)
        : !["GET", "HEAD"].includes(method)
    )
      return new Response(null, { status: 405 });
    if (Number(request.headers.get("content-length")) > 13 * 1024 * 1024)
      return new Response(null, { status: 413 });
    if (api && url.search) return new Response(null, { status: 400 });
    const headers = new Headers();
    for (const name of [
      "accept",
      "content-type",
      "content-encoding",
      "if-none-match",
      "if-modified-since",
      "range",
      "if-range",
      "origin",
      "sec-fetch-site",
      ...(api ? ["authorization", "x-device", "x-preview-role"] : []),
    ]) {
      if (request.headers.has(name))
        headers.set(name, request.headers.get(name));
    }
    headers.set("X-School-IP", ip);
    headers.set("X-Origin-Verify", env.ORIGIN_SECRET);
    const cacheable =
      method === "GET" &&
      !url.search &&
      !headers.has("range") &&
      /^\/(?:assets|canvaskit)\/[a-zA-Z0-9_./-]+\.(?:mp4|woff2?|ttf|otf|wav|png|wasm)$/.test(
        url.pathname,
      );
    const key = cacheable ? new Request(url.href) : null;
    if (key) {
      const cached = await caches.default.match(key);
      if (cached) return cached;
    }
    const result = await fetch(origin + url.pathname + url.search, {
      method,
      headers,
      body: api ? request.body : null,
      redirect: "manual",
      cache: "no-store",
    });
    if (result.status >= 300 && result.status < 400 && result.status !== 304)
      return new Response(null, { status: 502 });
    if (
      key &&
      result.status === 200 &&
      !result.headers.has("set-cookie") &&
      result.headers.get("cache-control")?.startsWith("public,")
    ) {
      ctx.waitUntil(caches.default.put(key, result.clone()));
    }
    return result;
  },
};
