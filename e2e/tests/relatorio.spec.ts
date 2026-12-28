import type { Route } from 'playwright/test';

import { expect, mapHosts, test, tileOf, tileRequests } from '../support/app.ts';

// O build publicado pode ter ou não a chave do satélite: os testes valem para os
// dois casos.
test.use({ allowedHosts: mapHosts });

test('explora os dados de exemplo e depois os remove', async ({ app, page }) => {
  await app.open();
  await app.loadExamples();
  await app.button(/^Talhão 3/).click();
  await expect(app.button(/^Média do talhão/)).toBeVisible();
  await app.radio('02 jun 2026').click();
  await app.button(/^Ponto P-02/).click();
  await expect(app.text(/02 jun, /)).toBeVisible();

  await app.section('Relatórios').click();
  await app.button('Sobre os talhões').click();
  await expect(app.text(/são criados na tela de coleta/)).toBeVisible();
  await page.mouse.click(195, 700);
  await expect(app.text(/são criados na tela de coleta/)).toBeHidden();

  await app.button('Remover exemplos').click();
  await expect(app.text('Os relatórios aparecem aqui')).toBeVisible();
});

test('compara perfis com toque longo', async ({ app }) => {
  await app.open();
  await app.loadExamples();
  await app.button(/^Talhão 3/).click();
  await app.longPress(app.button(/^Ponto P-01/), app.text('Comparando 2 pontos'));
  await app.longPress(app.button(/^Média do talhão/), app.text('Comparando 3 pontos'));
  await app.button('Limpar comparação').click();
  await expect(app.text('Comparando 3 pontos')).toBeHidden();
});

test('as preferências do mapa e do gráfico ficam salvas', async ({ app }) => {
  await app.open();
  await app.loadExamples();
  await app.button(/^Talhão 3/).click();

  await app.button('Configurar mapa').click();
  await app.radio(/^20–40 cm/).click();
  await app.button('Pronto').click();
  await app.button('Configurar gráfico').click();
  await app.radio('Barras').click();
  await app.radio('4 MPa').click();
  await app.button('Pronto').click();

  await app.reloadAfterSaving(/"criticalMpa":4/);
  await expect(app.text(/Cores do mapa: 20–40 cm/)).toBeVisible({ timeout: 25_000 });
  await app.button('Configurar gráfico').click();
  await expect(app.radio('Barras')).toBeChecked();
  await expect(app.radio('4 MPa')).toBeChecked();
});

test('o mapa mostra o lugar dos pontos e só pede imagens quando aberto', async ({ app, tiles }) => {
  await app.open();
  await app.loadExamples();
  expect(tiles).toEqual([]);
  await app.button(/^Talhão 3/).click();
  await expect(app.button(/^(Powered by Esri|© colaboradores do OpenStreetMap)/)).toBeVisible();
  await expect.poll(() => tiles.length).toBeGreaterThan(0);
  // Sudoeste de Piracicaba, na projeção de Mercator.
  for (const { zoom, x, y } of tiles.map(tileOf)) {
    const side = 2 ** zoom;
    expect((x / side) * 360 - 180).toBeCloseTo(-47.65, 1);
    expect(y / side).toBeCloseTo(0.5649, 2);
  }
});

test('mapa em tela cheia com zoom, escolha e volta', async ({ app, page }) => {
  await app.open();
  await app.loadExamples();
  await app.button(/^Talhão 3/).click();
  await app.button('Abrir mapa em tela cheia').click();
  await expect(app.button('Fechar mapa')).toBeVisible();

  const distance = async (): Promise<number> => {
    const mean = (await app.button(/^Média do talhão/).boundingBox())!;
    const point = (await app.button(/^Ponto P-08/).boundingBox())!;
    return Math.hypot(point.x - mean.x, point.y - mean.y);
  };
  const before = await distance();
  await page.mouse.move(195, 420);
  await expect(async () => {
    await page.mouse.wheel(0, -100);
    expect(await distance()).toBeGreaterThan(before * 1.3);
  }).toPass();
  await app.button('Ver tudo').click();

  await app.button(/^Ponto P-02/).click();
  await expect(app.text(/^Ponto P-02: /)).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(app.button('Fechar mapa')).toBeHidden();
  await expect(app.button(/^Ponto P-02/)).toBeVisible();
});

test('o ajuste do mapa em tela cheia continua no relatório', async ({ app, page }) => {
  await app.open();
  await app.loadExamples();
  await app.button(/^Talhão 3/).click();
  await app.button('Abrir mapa em tela cheia').click();
  await expect(app.button('Fechar mapa')).toBeVisible();

  // Onde cada pino está em relação ao centro do mapa.
  const framing = async (): Promise<readonly number[]> => {
    const map = (await page.getByRole('group', { name: /^Mapa do talhão/ }).boundingBox())!;
    const boxes = await Promise.all(
      [/^Média do talhão/, /^Ponto P-08/].map((name) => app.button(name).boundingBox()),
    );
    return boxes.flatMap((box) => [
      box!.x - map.x - map.width / 2,
      box!.y - map.y - map.height / 2,
    ]);
  };
  const distanceTo = async (expected: readonly number[]): Promise<number> =>
    Math.max(...(await framing()).map((value, index) => Math.abs(value - expected[index]!)));

  const whole = await framing();
  await page.mouse.move(120, 300);
  await page.mouse.down();
  await page.mouse.move(150, 325, { steps: 5 });
  await page.waitForTimeout(400);
  await page.mouse.move(165, 335, { steps: 5 });
  await page.waitForTimeout(200);
  await page.mouse.up();
  await expect.poll(() => distanceTo(whole)).toBeGreaterThan(20);
  await app.button('Aproximar').click();
  await expect(async () => {
    const before = await framing();
    await page.waitForTimeout(300);
    expect(await distanceTo(before)).toBeLessThan(1);
  }).toPass();
  const adjusted = await framing();

  await app.button('Fechar mapa').click();
  await expect(app.button('Abrir mapa em tela cheia')).toBeVisible();
  await expect.poll(() => distanceTo(adjusted)).toBeLessThan(2);
  await expect(app.button('Ver tudo')).toBeVisible();
});

test('sem as imagens, o mapa avisa e os pontos continuam lá', async ({ app, context, page }) => {
  await app.open();
  await app.loadExamples();
  const offline = (route: Route): Promise<void> => route.abort('internetdisconnected');
  await context.route(tileRequests, offline);
  await app.button(/^Talhão 3/).click();
  await expect(app.text(/^Não foi possível carregar a imagem/)).toBeVisible();
  await app.button(/^Ponto P-02/).click();

  await context.unroute(tileRequests, offline);
  await app.button('Tentar de novo').click();
  await expect(app.text(/^Não foi possível carregar a imagem/)).toBeHidden();
  expect(page.url()).toContain('relatorios');
});

test('gráfico em tela cheia com zoom', async ({ app, page }) => {
  await app.open();
  await app.loadExamples();
  await app.button(/^Talhão 3/).click();
  await app.button(/Abrir em tela cheia/).click();
  await expect(app.text('0–40 cm')).toBeVisible();
  await page.mouse.move(200, 400);
  await page.mouse.wheel(0, -300);
  await expect(app.text('0–40 cm')).toBeHidden();
  await app.button('Ver tudo').click();
  await expect(app.text('0–40 cm')).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(app.section('Relatórios')).toBeVisible();
});
