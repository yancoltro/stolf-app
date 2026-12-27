import { readFile } from 'node:fs/promises';

import type { Download } from 'playwright/test';

import { expect, sampleDepths, test } from '../support/app.ts';

const contentOf = async (download: Download): Promise<string> =>
  readFile(await download.path(), 'utf8');

test('baixa o CSV da coleta com camadas e leituras brutas', async ({ app, page }) => {
  await app.open();
  await app.register(sampleDepths);
  await app.button('Concluir ponto').click();
  await app.button('Coletar P-02').click();

  await app.section('Exportar').click();
  await page.getByRole('switch', { name: /^Leituras brutas/ }).click();
  const downloads: Download[] = [];
  page.on('download', (download) => downloads.push(download));
  await app.button('Exportar e compartilhar').click();
  await expect.poll(() => downloads.length).toBe(2);

  const byName = new Map(downloads.map((item) => [item.suggestedFilename(), item]));
  const raw = byName.get('leituras_brutas.csv');
  const layersName = [...byName.keys()].find((name) =>
    /^stolf_talhao1_\d{4}-\d{2}-\d{2}\.csv$/.test(name),
  );
  expect(layersName).toBeDefined();

  const layers = (await contentOf(byName.get(layersName!)!)).trim().split(/\r?\n/);
  expect(layers).toHaveLength(5);
  expect(layers[0]).toBe('ponto,lat,lon,camada_cm,N_imp_dm,R_MPa');
  expect(layers[1]).toMatch(/^P-01,-22\.72510,-47\.64930,0-5,/);
  expect(layers[4]).toMatch(/,15-20,7\.3,5\.50$/);
  expect((await contentOf(raw!)).trim().split(/\r?\n/)).toHaveLength(1 + sampleDepths.length);
});

test('sem coletas, explica o que fazer', async ({ app }) => {
  await app.open('#/exportar');
  await expect(app.text(/Ainda não há dados para exportar/)).toBeVisible();
  await app.button('Coletar primeiro ponto').click();
  await expect(app.text('Novo ponto')).toBeVisible();
});
