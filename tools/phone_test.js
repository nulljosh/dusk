// Opens the web build the way an iPhone does and plays the start of it: node tools/phone_test.js build/web OUT_DIR
// The game once drew itself for a screen three times too big here, and nothing else we run would notice.
const { chromium, devices } = require("playwright"), http = require("http"), fs = require("fs"), path = require("path");
const [, , web, out] = process.argv, site = path.join(__dirname, "../site");
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".png": "image/png", ".svg": "image/svg+xml", ".woff2": "font/woff2" };
const server = http.createServer((q, r) => {
  let p = q.url.split("?")[0];
  if (p.endsWith("/")) p += "index.html";
  const f = [path.join(web, p), path.join(site, p)].find(fs.existsSync);
  if (!f) return r.writeHead(404).end();
  r.writeHead(200, { "Content-Type": TYPES[path.extname(f)] || "application/octet-stream" });
  fs.createReadStream(f).pipe(r);
});
let bad = 0;
const want = (ok, what) => { console.log(ok ? "ok  " : "FAIL", what); if (!ok) bad++; };

// How much of a box, in the game's own units from the middle of the screen, is close to a colour.
async function share(page, name, box, rgb, wide) {
  const shot = await page.screenshot({ path: path.join(out, name + ".png") });
  return page.evaluate(async ({ b64, box, rgb, wide }) => {
    const img = await createImageBitmap(await (await fetch("data:image/png;base64," + b64)).blob());
    const c = new OffscreenCanvas(img.width, img.height).getContext("2d");
    c.drawImage(img, 0, 0);
    const k = wide ? Math.min(img.width / 1280, img.height / 800) : Math.min(img.width / 660, img.height / 1000);
    const d = c.getImageData(img.width / 2 + box[0] * k, img.height / 2 + box[1] * k, box[2] * k, Math.max(1, box[3] * k)).data;
    let n = 0;
    for (let i = 0; i < d.length; i += 4) if (rgb.every((v, j) => Math.abs(d[i + j] - v) < 24)) n++;
    return n / (d.length / 4);
  }, { b64: shot.toString("base64"), box, rgb, wide });
}

async function play(browser, name, device, wide) {
  const page = await (await browser.newContext(device)).newPage();
  page.on("pageerror", (e) => want(false, `${name}: ${e.message}`));
  page.on("console", (m) => { if (/SCRIPT ERROR|SHADER ERROR/.test(m.text())) want(false, `${name}: ${m.text()}`); });
  await page.goto(`http://127.0.0.1:${server.address().port}/`);
  await page.waitForFunction(() => !document.getElementById("wait"), null, { timeout: 90000 });
  await page.waitForTimeout(6000);
  // "How to play" is the second button, a dark panel. If the game has the wrong size, it is somewhere else.
  const button = await share(page, name + "_menu", [-150, -36, 300, 8], [45, 32, 80], wide);
  want(button > 0.8, `${name}: the menu is in the middle of the screen (${button.toFixed(2)})`);
  const { width: w, height: h } = page.viewportSize();
  await page.touchscreen.tap(w / 2, h / 2 - 84 * (wide ? h / 800 : w / 660));
  await page.waitForTimeout(2500);
  await page.screenshot({ path: path.join(out, name + "_lesson.png") });
  const touch = await page.context().newCDPSession(page);
  const send = (type, x, y) => touch.send("Input.dispatchTouchEvent", { type, touchPoints: type === "touchEnd" ? [] : [{ x, y }] });
  await send("touchStart", w / 2, h * 0.6);
  for (let i = 1; i <= 10; i++) await send("touchMove", w / 2 + i * 8, h * 0.6);
  await page.waitForTimeout(2500);
  await page.screenshot({ path: path.join(out, name + "_drag.png") });
  await send("touchEnd");
}

server.listen(0, async () => {
  fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch({ channel: process.env.CI ? "chrome" : undefined, args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
  await Promise.all([
    play(browser, "upright", devices["iPhone 15 Pro"], false),
    play(browser, "sideways", devices["iPhone 15 Pro landscape"], true),
  ]).catch((e) => want(false, e.message));
  await browser.close();
  server.close();
  console.log("PHONE DONE", bad, "failed");
  process.exit(bad ? 1 : 0);
});
