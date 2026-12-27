import { expect, test } from '../support/app.ts';

test('explora os dados de exemplo e depois os remove', async ({ app }) => {
  await app.open();
  await app.loadExamples();
  await app.button(/^Talhão 3/).click();
  await expect(app.button(/^Média do talhão/)).toBeVisible();
  await app.radio('02 jun 2026').click();
  await app.button(/^Ponto P-02/).click();
  await expect(app.text(/02 jun, /)).toBeVisible();

  await app.section('Relatórios').click();
  await app.button('Remover exemplos').click();
  await expect(app.text('Os relatórios aparecem aqui')).toBeVisible();
});

test('compara perfis com toque longo', async ({ app }) => {
  await app.open();
  await app.loadExamples();
  await app.button(/^Talhão 3/).click();
  await app.longPress(app.button(/^Ponto P-01/));
  await app.longPress(app.button(/^Média do talhão/));
  await expect(app.text('Comparando 3 pontos')).toBeVisible();
  await app.button('Limpar comparação').click();
  await expect(app.text('Comparando 3 pontos')).toBeHidden();
});

test('as preferências do mapa e do gráfico ficam salvas', async ({ app, page }) => {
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

  await page.reload();
  await expect(app.text(/Cores do mapa: 20–40 cm/)).toBeVisible({ timeout: 25_000 });
  await app.button('Configurar gráfico').click();
  await expect(app.radio('Barras')).toBeChecked();
  await expect(app.radio('4 MPa')).toBeChecked();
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
