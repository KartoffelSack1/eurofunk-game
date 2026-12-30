import { createRequire } from 'node:module';
const require = createRequire('/home/user/tools/render/x.js');
const puppeteer = (await import(require.resolve('puppeteer-core'))).default;
const [html, out, w, h] = process.argv.slice(2);
const b = await puppeteer.launch({ executablePath: '/usr/bin/google-chrome', headless: true, args: ['--no-sandbox', '--allow-file-access-from-files'] });
const p = await b.newPage(); await p.setViewport({ width: +w, height: +h });
await p.goto('file://' + html);
await p.evaluate(() => document.fonts.ready);
await p.screenshot({ path: out }); await b.close();
