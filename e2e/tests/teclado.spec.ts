import { devices, type Page } from 'playwright/test';

import { expect, test } from '../support/app.ts';

const { defaultBrowserType: _, ...android } = devices['Galaxy S9+'];
test.use(android);

/** Teclados que os campos em foco pedem ao celular, vistos a cada quadro desenhado. */
const watchKeyboards = async (page: Page): Promise<() => Promise<readonly string[]>> => {
  const seen = await page.evaluateHandle(() => {
    const seen = new Set<string>();
    const look = (): void => {
      const active = document.activeElement;
      if (active instanceof HTMLInputElement) seen.add(active.inputMode || 'letras');
    };
    const watch = (): void => {
      look();
      requestAnimationFrame(watch);
    };
    document.addEventListener('focusin', look, true);
    watch();
    return seen;
  });
  return () => seen.evaluate((values) => [...values]);
};

test('a profundidade abre o teclado numérico, também entre um golpe e outro', async ({ app, page }) => {
  await app.open();
  const field = page.getByLabel(/^Digitar profundidade/);
  await expect(field).toHaveAttribute('inputmode', 'decimal');
  const keyboards = await watchKeyboards(page);
  await field.tap();
  await app.register(['6', '9,5']);
  await field.tap();
  await expect(field).toBeFocused();
  await expect(app.text('1 golpe · 9,5 cm')).toBeVisible();
  expect(await keyboards()).toEqual(['decimal']);
});

test('os nomes continuam com o teclado de letras', async ({ app, page }) => {
  await app.open();
  await app.button(/^Trocar talhão/).click();
  const field = page.getByLabel(/^Ou crie um novo talhão/);
  await field.tap();
  await expect(field).toBeFocused();
  await expect(field).not.toHaveAttribute('inputmode');
});
