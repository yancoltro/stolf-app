import { expect, test } from '../support/app.ts';

test.use({ allowedHosts: /^(localhost|tile\.openstreetmap\.org|ibasemaps-api\.arcgis\.com)$/ });

test('mostra o terreno por satélite e troca para ruas', async ({ app, page, tiles }) => {
  await app.open();
  await app.loadExamples();
  await app.button(/^Talhão 3/).click();
  await expect(app.button(/^Powered by Esri/)).toBeVisible();
  await expect.poll(() => tiles.length).toBeGreaterThan(0);
  for (const tile of tiles) {
    expect(tile).toMatch(/World_Imagery\/MapServer\/tile\/\d+\/\d+\/\d+\?token=teste$/);
  }

  await app.button('Configurar mapa').click();
  await expect(app.radio('Satélite')).toBeChecked();
  await app.radio('Ruas').click();
  await app.button('Pronto').click();
  await expect(app.button(/^© colaboradores do OpenStreetMap/)).toBeVisible();

  await page.reload();
  await expect(app.button(/^© colaboradores do OpenStreetMap/)).toBeVisible({ timeout: 25_000 });
});
