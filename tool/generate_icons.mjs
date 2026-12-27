// Gera os ícones PNG do app a partir do logo. Precisa do Playwright.
//
//   node tool/generate_icons.mjs
import { createRequire } from 'node:module';
import { mkdir, readFile } from 'node:fs/promises';

const { chromium } = createRequire(import.meta.url)('playwright');

const icons = [
  { file: 'Icon-192.png', size: 192, radius: 0.225, logo: 0.8 },
  { file: 'Icon-512.png', size: 512, radius: 0.225, logo: 0.8 },
  // O sistema recorta estes: o fundo vai até a borda e o logo fica no centro.
  { file: 'Icon-maskable-192.png', size: 192, radius: 0, logo: 0.62 },
  { file: 'Icon-maskable-512.png', size: 512, radius: 0, logo: 0.62 },
  { file: 'apple-touch-icon.png', size: 180, radius: 0, logo: 0.74 },
];

const logo = await readFile(new URL('logo.svg', import.meta.url), 'utf8');
const folder = new URL('../web/icons/', import.meta.url);
await mkdir(folder, { recursive: true });
const browser = await chromium.launch();
const page = await browser.newPage();
for (const { file, size, radius, logo: scale } of icons) {
  await page.setViewportSize({ width: size, height: size });
  await page.setContent(`<style>
    body { margin: 0 }
    div { width: ${size}px; height: ${size}px; background: #1E3A2A;
      border-radius: ${size * radius}px; display: grid; place-items: center }
    svg { width: ${size * scale}px; height: ${size * scale}px }
  </style><div>${logo}</div>`);
  await page.screenshot({
    path: new URL(file, folder).pathname,
    omitBackground: true,
  });
}
await browser.close();
