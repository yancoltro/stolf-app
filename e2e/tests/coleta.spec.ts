import { expect, mapHosts, sampleDepths, test } from '../support/app.ts';

test.describe('até o mapa', () => {
  test.use({ allowedHosts: mapHosts });

  test('coleta um ponto com GPS, vê o perfil e abre o ponto no mapa', async ({ app, page }) => {
    await app.open();
    await expect(app.button(/^GPS ±3 m/)).toBeVisible();

    await app.register(sampleDepths);
    await expect(app.button(/15–20 cm, 5,5 MPa/)).toBeVisible();
    await app.button('Concluir ponto').click();
    await expect(app.text('P-01 salvo')).toBeVisible();

    await app.button('Ver no mapa').click();
    await expect(page).toHaveURL(/#\/relatorios\/.+\?ponto=/);
    await expect(app.button(/^Ponto P-01/)).toBeVisible();
  });
});

test('o ponto em andamento e os salvos sobrevivem a recarregar a página', async ({ app }) => {
  await app.open();
  await app.register(['6', '10', '15']);
  await app.button('Concluir ponto').click();
  await app.button('Coletar P-02').click();
  await app.register(['4', '9,5']);
  await expect(app.text('1 golpe · 9,5 cm')).toBeVisible();

  await app.reloadAfterSaving(/"readings":\[\[0,4\],\[1,9\.5\]\]/);
  await expect(app.text('P-02')).toBeVisible({ timeout: 25_000 });
  await expect(app.text('1 golpe · 9,5 cm')).toBeVisible();
  await app.section('Relatórios').click();
  await expect(app.text('1 talhão · 1 ponto')).toBeVisible();
});

test('não deixa registrar profundidade menor que a última', async ({ app }) => {
  await app.open();
  await app.register(['10']);
  await app.type('Digitar profundidade em centímetros', '8');
  await expect(app.button(/mínimo 10,0 centímetros/)).toBeVisible();
  await app.type('Digitar profundidade em centímetros', '12');
  await app.button(/^Registrar/).click();
  await expect(app.text('1 golpe · 12 cm')).toBeVisible();
});

test('desfaz leituras e a conclusão do ponto', async ({ app }) => {
  await app.open();
  await app.register(['6', '10', '15']);
  await app.button('Desfazer última leitura').click();
  await expect(app.text('1 golpe · 10 cm')).toBeVisible();
  await app.button('Concluir ponto').click();
  await app.button('Desfazer conclusão e voltar ao ponto').click();
  await expect(app.text('1 golpe · 10 cm')).toBeVisible();
});

test('troca para um talhão novo', async ({ app, page }) => {
  await app.open();
  await app.button(/^Trocar talhão/).click();
  await app.type('Ou crie um novo talhão', 'Baixada');
  await page.keyboard.press('Enter');
  await expect(app.button(/Baixada/)).toBeVisible();
});

test('sem permissão de localização a coleta continua', async ({ app, context }) => {
  await context.clearPermissions();
  await app.open();
  await app.register(['6', '10']);
  await app.button('Concluir ponto').click();
  await expect(app.text(/sem GPS/)).toBeVisible();
});

test.describe('com animações', () => {
  test.use({ contextOptions: { reducedMotion: 'no-preference' } });

  test('abertura, golpe animado e som ao concluir', async ({ app, page }) => {
    await page.addInitScript(() => {
      const start = AudioBufferSourceNode.prototype.start;
      AudioBufferSourceNode.prototype.start = function (...args) {
        document.documentElement.dataset.som = 'tocou';
        return start.apply(this, args);
      };
    });
    await page.goto('./');
    await expect(page).toHaveURL(/#\/coletar$/, { timeout: 25_000 });
    await app.register(['6', '10']);
    await app.button('Concluir ponto').click();
    await expect(page.locator('html[data-som=tocou]')).toBeAttached();
    await expect(app.button('Coletar P-02')).toBeVisible();
  });
});
