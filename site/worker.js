// lanternjack.jaybulb.com is static files. This only runs for /film/*: Safari asks for byte ranges before it plays a video.
export default {
  async fetch(req, env) {
    const res = await env.ASSETS.fetch(req);
    const range = /^bytes=(\d*)-(\d*)$/.exec(req.headers.get("Range")?.trim() ?? "");
    if (res.status !== 200 || req.method !== "GET" || !range || (!range[1] && !range[2])) return res;
    const buf = await res.arrayBuffer(), size = buf.byteLength;
    const start = range[1] ? Number(range[1]) : Math.max(0, size - Number(range[2]));
    const end = range[1] && range[2] ? Math.min(Number(range[2]), size - 1) : size - 1;
    const h = new Headers(res.headers);
    if (start > end) return new Response(null, { status: 416, headers: { "Content-Range": `bytes */${size}` } });
    h.set("Content-Range", `bytes ${start}-${end}/${size}`);
    h.set("Content-Length", String(end - start + 1));
    h.set("Accept-Ranges", "bytes");
    return new Response(buf.slice(start, end + 1), { status: 206, headers: h });
  },
};
