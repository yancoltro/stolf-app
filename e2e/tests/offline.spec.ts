import type { AddressInfo } from 'node:net';

import { expect, test } from '../support/app.ts';
import { basePathOf, buildFolder, serve } from '../support/server.ts';

const offlineReady = (): Promise<boolean> =>
  navigator.serviceWorker.ready.then(async () => {
    const [name] = (await caches.keys()).filter((key) => key.startsWith('stolfapp-'));
    if (name === undefined) return false;
    const files = await (await caches.open(name)).keys();
    return files.some((file) => file.url.endsWith('.wasm'));
  });

test('depois da primeira visita, abre e coleta sem internet', async ({ app, context, page }) => {
  await app.open();
  await expect.poll(() => page.evaluate(offlineReady), { timeout: 20_000 }).toBe(true);

  await context.setOffline(true);
  await page.reload();
  await expect(app.section('Sobre')).toBeVisible({ timeout: 25_000 });
  await app.register(['6', '10', '15']);
  await app.button('Concluir ponto').click();
  await expect(app.text('P-01 salvo')).toBeVisible();
});

test('uma versão nova entra em uso na abertura seguinte, sem perder dados', async ({ app, page }) => {
  let folder = buildFolder('web');
  const server = await serve(() => folder);
  const { port } = server.address() as AddressInfo;
  const url = `http://localhost:${port}${basePathOf(folder)}#/coletar`;
  const cacheNames = () => page.evaluate(() => caches.keys());
  try {
    await page.goto(url);
    await app.register(['6', '10']);
    await expect.poll(() => page.evaluate(offlineReady), { timeout: 20_000 }).toBe(true);
    const [first] = await cacheNames();

    // Abre com a versão guardada e baixa a nova em segundo plano.
    folder = buildFolder('web-preview');
    await page.reload();
    await expect(app.text('1 golpe · 10 cm')).toBeVisible({ timeout: 25_000 });
    await expect
      .poll(() => page.evaluate(async () => (await navigator.serviceWorker.ready).waiting !== null), {
        timeout: 20_000,
      })
      .toBe(true);

    await page.reload();
    await expect(app.text('1 golpe · 10 cm')).toBeVisible({ timeout: 25_000 });
    await expect.poll(async () => (await cacheNames()).includes(first!)).toBe(false);
    await app.section('Equipamentos').click();
    await expect(app.button('Novo equipamento')).toBeEnabled();
  } finally {
    server.closeAllConnections();
    server.close();
  }
});
