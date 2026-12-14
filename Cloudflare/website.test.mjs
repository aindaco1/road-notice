import assert from "node:assert/strict";
import test from "node:test";
import worker from "./website.mjs";

const apex = "https://finemenot.xyz";

test("serves the website, icon and both feeds from the Pages project", async (t) => {
  const paths = ["/", "/app-icon.png", "/data/manifest.json", "/data/v2/manifest.json",
    "/data/cameras-2026-12-07-example-legacy.json", "/data/v2/cameras.json",
    "/data/speed-limit-coverage.json"];
  const get = t.mock.method(globalThis, "fetch", async () => new Response("file"));
  for (const path of paths) {
    const response = await worker.fetch(new Request(apex + path + "?test=1", {
      headers: { Cookie: "test=value", Authorization: "test", "If-None-Match": '"v1"' },
    }));
    assert.equal(await response.text(), "file");
    const [url, options] = get.mock.calls.at(-1).arguments;
    assert.equal(url, "https://aindaco1.github.io/road-notice" + path);
    assert.equal(options.method, "GET");
    assert.equal(options.redirect, "manual");
    assert.deepEqual([...options.headers], [["if-none-match", '"v1"']]);
  }
});

test("redirects HTTP and rejects unsupported requests without contacting Pages", async (t) => {
  const get = t.mock.method(globalThis, "fetch", async () => new Response("unexpected"));
  const redirect = await worker.fetch(new Request("http://finemenot.xyz/data/manifest.json?q=1"));
  assert.equal(redirect.status, 301);
  assert.equal(redirect.headers.get("location"), apex + "/data/manifest.json?q=1");
  assert.equal((await worker.fetch(new Request(apex, { method: "POST" }))).status, 405);
  assert.equal((await worker.fetch(new Request("https://example.com/"))).status, 404);
  assert.equal((await worker.fetch(new Request(apex + "//example.com/file"))).status, 404);
  assert.equal(get.mock.callCount(), 0);
});

test("preserves HEAD and conditional responses, stops redirect loops and fails closed", async (t) => {
  const get = t.mock.method(globalThis, "fetch", async () => new Response(null, { status: 304 }));
  const request = new Request(apex + "/", { method: "HEAD" });
  assert.equal((await worker.fetch(request)).status, 304);
  assert.equal(get.mock.calls[0].arguments[1].method, "HEAD");
  get.mock.mockImplementation(async () => Response.redirect(apex, 301));
  assert.equal((await worker.fetch(request)).status, 502);
  get.mock.mockImplementation(async () => { throw new Error("upstream failed"); });
  assert.equal((await worker.fetch(request)).status, 502);
});
