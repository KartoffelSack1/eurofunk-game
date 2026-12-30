// node shoot.mjs scene.json out.png cam look
import fs from 'node:fs'; import http from 'node:http'; import path from 'node:path';
import puppeteer from 'puppeteer-core';
const [, , json, out, cam, look] = process.argv, here = import.meta.dirname;
const vec = (s, n) => { const v = (s || '').split(',').map(Number); if (v.length !== 3 || v.some(x => !Number.isFinite(x))) { console.error(`bad ${n}: "${s}" (want x,y,z)`); process.exit(2); } return v; };
const C = vec(cam, 'camera'), T = vec(look, 'look'), W = +(process.env.WIDTH || 1600), H = +(process.env.HEIGHT || 900), FOV = +(process.env.FOV || 70);
const page0 = `<!doctype html><style>body{margin:0;overflow:hidden}canvas{display:block}</style><script type="importmap">{"imports":{"three":"/node_modules/three/build/three.module.js"}}</script><script type="module" src="/scene.js"></script>`;
const srv = http.createServer((q, r) => {
  const p = new URL(q.url, 'http://x').pathname;
  if (p === '/favicon.ico') return r.writeHead(204), r.end();
  if (p === '/') return r.setHeader('content-type', 'text/html'), r.end(page0);
  const f = path.join(here, path.normalize(p));
  if (!/^\/(scene\.js|node_modules\/three\/build\/[\w.]+)$/.test(p) || !fs.existsSync(f)) return r.writeHead(404), r.end();
  r.setHeader('content-type', 'text/javascript'); r.end(fs.readFileSync(f));
}).listen(0, '127.0.0.1'); await new Promise(r => srv.once('listening', r));
const b = await puppeteer.launch({ executablePath: process.env.CHROME || '/usr/bin/google-chrome', headless: true, protocolTimeout: 600000, args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--proxy-bypass-list=127.0.0.1'] });
let code = 0;
try {
  const p = await b.newPage(); await p.setViewport({ width: W, height: H });
  p.on('console', m => m.type() === 'error' && console.error('[page]', m.text())); p.on('pageerror', e => console.error('[page]', e.message));
  await p.goto(`http://127.0.0.1:${srv.address().port}/`); await p.waitForFunction('window.ready', { timeout: 60000 });
  console.log(await p.evaluate((d, c, t, w, h, f) => window.renderPlace(d, c, t, w, h, f), JSON.parse(fs.readFileSync(json, 'utf8'), (k, v) => ['parts', 'lights', 'guis', 'kids'].includes(k) && !Array.isArray(v) ? [] : v), C, T, W, H, FOV));
  await p.screenshot({ path: out }); console.log('wrote', out);
} catch (e) { console.error(e.message); code = 1; } finally { await b.close(); srv.close(); }
process.exit(code);
