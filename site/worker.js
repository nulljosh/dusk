// lanternjack.jaybulb.com is static files. This only runs for /film/*: Safari asks for byte ranges before it plays a video,
// and the host takes files up to 25 MB, so a longer film is kept in pieces (film/NAME.json lists their sizes) and joined here.
const range = (req, size) => {
  const m = /^bytes=(\d*)-(\d*)$/.exec(req.headers.get("Range")?.trim() ?? "");
  if (!m || (!m[1] && !m[2])) return null;
  return m[1] ? [Number(m[1]), m[2] ? Math.min(Number(m[2]), size - 1) : size - 1] : [Math.max(0, size - Number(m[2])), size - 1];
};
const reply = (body, size, part, headers) => {
  const h = new Headers(headers);
  h.set("Accept-Ranges", "bytes");
  if (part && part[0] > part[1]) return new Response(null, { status: 416, headers: { "Content-Range": `bytes */${size}` } });
  h.set("Content-Length", String(part ? part[1] - part[0] + 1 : size));
  if (part) h.set("Content-Range", `bytes ${part[0]}-${part[1]}/${size}`);
  return new Response(body, { status: part ? 206 : 200, headers: h });
};

async function joined(req, env, url, list) {
  const size = list.reduce((a, b) => a + b, 0), part = range(req, size), [from, to] = part ?? [0, size - 1];
  const headers = { "Content-Type": "video/mp4", "Cache-Control": "public, max-age=3600" };
  if (req.method === "HEAD" || from > to) return reply(null, size, part, headers);
  const { readable, writable } = new FixedLengthStream(to - from + 1);
  const send = async () => {
    const out = writable.getWriter();
    for (let i = 0, at = 0; i < list.length; at += list[i++]) {
      if (at > to || at + list[i] <= from) continue;
      const buf = await (await env.ASSETS.fetch(new URL(`${url.pathname}.${i}.bin`, url))).arrayBuffer();
      await out.write(new Uint8Array(buf, Math.max(0, from - at), Math.min(to - at + 1, list[i]) - Math.max(0, from - at)));
    }
    await out.close();
  };
  send().catch(() => {});  // the viewer closed the page or skipped ahead
  return reply(readable, size, part, headers);
}

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.method !== "GET" && req.method !== "HEAD") return env.ASSETS.fetch(req);
    if (url.pathname === "/film/guide.mp4") {
      const list = await env.ASSETS.fetch(new URL("/film/guide.json", url));
      if (list.ok) return joined(req, env, url, await list.json());
    }
    const res = await env.ASSETS.fetch(req);
    if (res.status !== 200 || req.method !== "GET") return res;
    const size = Number(res.headers.get("Content-Length")), wants = req.headers.has("Range");
    if (!wants) return res;
    const buf = await res.arrayBuffer(), part = range(req, buf.byteLength || size);
    return part ? reply(part[0] > part[1] ? null : buf.slice(part[0], part[1] + 1), buf.byteLength, part, res.headers) : new Response(buf, res);
  },
};
