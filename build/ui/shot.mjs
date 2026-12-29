// node shot.mjs HTML_DIR OUT_DIR WIDTHxHEIGHT SUFFIX : each page to out/ui-<name><suffix>.png
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const require = createRequire('/home/user/tools/render/x.js');
const puppeteer = (await import(require.resolve('puppeteer-core'))).default;
const [dir, out, size, suffix = ''] = process.argv.slice(2);
const [width, height] = size.split('x').map(Number);
const browser = await puppeteer.launch({ executablePath: process.env.CHROME || '/usr/bin/google-chrome', headless: true, args: ['--no-sandbox', '--allow-file-access-from-files'] });
const page = await browser.newPage();
await page.setViewport({ width, height });
for (const file of fs.readdirSync(dir).filter(f => f.endsWith('.html')).sort()) {
  await page.goto('file://' + path.join(dir, file));
  await page.evaluate(async () => {
    await document.fonts.ready;
    for (const box of document.querySelectorAll('[data-fit]')) { // TextScaled
      const span = box.firstChild; span.style.display = 'block'; span.style.width = 'max-content'; span.style.alignSelf = 'center'; let n = box.clientHeight;
      do { box.style.fontSize = n / 1.2 + 'px'; box.style.lineHeight = n + 'px'; n *= 0.94; } while (n > 4 && span.offsetWidth > box.clientWidth * 1.05);
    }
  });
  await page.screenshot({ path: path.join(out, `ui-${file.replace('.html', '')}${suffix}.png`) });
}
await browser.close();
