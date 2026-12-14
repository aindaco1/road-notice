// GitHub Pages publishes the static site and both feeds under this project path.
// Keep the upstream fixed and omit cookies, authorization and query parameters.
const project = "https://aindaco1.github.io/road-notice";

function unavailable() {
  return new Response("Website temporarily unavailable", {
    status: 502,
    headers: { "Cache-Control": "no-store" },
  });
}

export default {
  async fetch(request) {
    const url = new URL(request.url);
    if (url.hostname !== "finemenot.xyz") {
      return new Response("Not found", { status: 404 });
    }
    if (url.protocol !== "https:") {
      return Response.redirect("https://finemenot.xyz" + url.pathname + url.search, 301);
    }
    const { method } = request;
    if (method !== "GET" && method !== "HEAD") {
      return new Response(null, { status: 405, headers: { Allow: "GET, HEAD" } });
    }
    // Only forward public, unencoded file paths within this Pages project.
    if (!/^\/(?:[\w.-]+\/)*[\w.-]*$/.test(url.pathname)) {
      return new Response("Not found", { status: 404 });
    }
    const headers = new Headers();
    for (const name of ["If-None-Match", "If-Modified-Since", "Range", "If-Range"]) {
      if (request.headers.has(name)) headers.set(name, request.headers.get(name));
    }
    try {
      const response = await fetch(project + url.pathname, {
        method, headers, redirect: "manual",
      });
      // Restoring the Pages custom domain would redirect back here.
      if (response.status >= 300 && response.status < 400 && response.status !== 304) {
        return unavailable();
      }
      return response;
    } catch {
      return unavailable();
    }
  },
};
