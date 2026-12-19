// Pages advanced mode. API traffic goes to a private Worker service binding.
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname !== "/healthz" && !url.pathname.startsWith("/api/"))
      return env.ASSETS.fetch(request);
    const fail = (error, status) =>
      Response.json(
        { error },
        {
          status,
          headers: {
            "cache-control": "no-store",
            "x-content-type-options": "nosniff",
          },
        },
      );
    if (url.protocol !== "https:") return fail("forbidden", 403);
    const origin = request.headers.get("origin");
    if (
      url.pathname !== "/healthz" &&
      (url.hostname !== "baghdadia-school.pages.dev" ||
        request.headers.get("sec-fetch-site") === "cross-site" ||
        (origin !== null && origin !== url.origin))
    )
      return fail("forbidden", 403);
    if (url.search || !/^\/(?:api\/[A-Za-z]+|healthz)$/.test(url.pathname))
      return fail("invalid", 400);
    const headers = new Headers();
    for (const key of [
      "cf-connecting-ip",
      "content-type",
      "content-encoding",
      "authorization",
      "x-device",
      "x-preview-role",
      "origin",
      "sec-fetch-site",
    ]) {
      if (request.headers.has(key)) headers.set(key, request.headers.get(key));
    }
    try {
      return await env.API.fetch(
        new Request(request, { headers, redirect: "manual" }),
      );
    } catch {
      return fail("server", 503);
    }
  },
};
