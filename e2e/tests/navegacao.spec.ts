import { expect, mapHosts, test, type Section } from '../support/app.ts';

const pages: readonly (readonly [Section, RegExp])[] = [
  ['Relatórios', /#\/relatorios$/],
  ['Equipamentos', /#\/equipamentos$/],
  ['Exportar', /#\/exportar$/],
  ['Sobre', /#\/sobre$/],
  ['Coletar', /#\/coletar$/],
];

const screens = [
  { name: 'celular pequeno', width: 360, height: 596, menu: 'embaixo' },
  { name: 'celular', width: 390, height: 844, menu: 'embaixo' },
  { name: 'tablet', width: 820, height: 1180, menu: 'embaixo' },
  { name: 'computador', width: 1280, height: 800, menu: 'ao lado' },
] as const;

for (const { name, menu, ...viewport } of screens) {
  test.describe(name, () => {
    test.use({ viewport });

    test(`menu ${menu} leva a todas as telas`, async ({ app, page }) => {
      await app.open();
      const box = await app.section('Sobre').boundingBox();
      expect(box!.x + box!.width).toBeLessThanOrEqual(viewport.width);
      switch (menu) {
        case 'embaixo':
          expect(box!.y).toBeGreaterThan(viewport.height - 100);
          break;
        case 'ao lado':
          expect(box!.x + box!.width).toBeLessThan(260);
          break;
        default:
          menu satisfies never;
      }
      for (const [section, url] of pages) {
        await app.section(section).click();
        await expect(page).toHaveURL(url);
      }
      await page.goBack();
      await expect(page).toHaveURL(/#\/sobre$/);
    });
  });
}

test('ao girar o tablet, os talhões continuam em uma coluna', async ({ app, page }) => {
  const upright = { width: 800, height: 1148 };
  await app.open();
  await app.loadExamples();
  for (const { pageWidth, ...viewport } of [
    { ...upright, pageWidth: 760 },
    { width: upright.height, height: upright.width, pageWidth: 640 },
  ]) {
    await page.setViewportSize(viewport);
    await expect(async () => {
      const [first, second] = [
        (await app.button(/^Talhão 3/).boundingBox())!,
        (await app.button(/^Várzea norte/).boundingBox())!,
      ];
      expect(second.y).toBeGreaterThan(first.y + first.height);
      expect(second.x).toBe(first.x);
      expect(first.width).toBe(pageWidth);
      expect(second.width).toBe(first.width);
    }).toPass();
  }
});

test('o botão principal fica embaixo, na largura de cada tela', async ({ app, page }) => {
  await app.open();
  await app.register(['6', '10']);
  await app.button('Concluir ponto').click();
  await app.button(/^Coletar P-02/).click();
  for (const { pageWidth, ...viewport } of [
    { width: 1920, height: 950, pageWidth: 800 },
    { width: 1366, height: 650, pageWidth: 640 },
  ]) {
    await page.setViewportSize(viewport);
    for (const [section, name] of [
      ['Equipamentos', /^Novo equipamento/],
      ['Exportar', 'Exportar e compartilhar'],
    ] as const) {
      await app.section(section).click();
      await expect(async () => {
        const box = (await app.button(name).boundingBox())!;
        expect(box.y + box.height).toBeGreaterThan(viewport.height - 30);
        expect(box.width).toBe(pageWidth);
      }).toPass();
    }
  }
});

test('no computador, o conteúdo não muda de lugar ao trocar de tela', async ({ app, page }) => {
  await page.setViewportSize({ width: 2560, height: 1330 });
  await app.open();
  const titleLeft = async (title: string) =>
    (await page.getByRole('heading', { name: title, exact: true }).boundingBox())!.x;
  const expected = await titleLeft('P-01');
  for (const section of ['Relatórios', 'Equipamentos', 'Exportar', 'Sobre'] as const) {
    await app.section(section).click();
    await expect.poll(() => titleLeft(section)).toBe(expected);
  }
});

test.describe('relatório de um talhão em telas maiores', () => {
  test.use({ allowedHosts: mapHosts });

  test('em pé ou deitado, o gráfico fica embaixo do mapa', async ({ app, page }) => {
    const upright = { width: 800, height: 1148 };
    await app.open();
    await app.loadExamples();
    await app.button(/^Talhão 3/).click();
    for (const viewport of [upright, { width: upright.height, height: upright.width }]) {
      await page.setViewportSize(viewport);
      await expect(async () => {
        const map = (await app.button('Configurar mapa').boundingBox())!;
        const chart = (await app.button('Configurar gráfico').boundingBox())!;
        expect(chart.y).toBeGreaterThan(map.y + 200);
        expect(Math.abs(chart.x - map.x)).toBeLessThan(40);
      }).toPass();
    }
  });

  test('no notebook, a roda do mouse sobre o mapa rola a página', async ({ app, page }) => {
    await page.setViewportSize({ width: 1366, height: 650 });
    await app.open();
    await app.loadExamples();
    await app.button(/^Talhão 3/).click();
    const chart = app.button('Configurar gráfico');
    const before = (await chart.boundingBox())!.y;
    await page.mouse.move(790, 300);
    await expect(async () => {
      await page.mouse.wheel(0, 200);
      expect((await chart.boundingBox())!.y).toBeLessThan(before - 150);
    }).toPass();
  });
});

test('o cadastro de equipamento ainda não está liberado', async ({ app, page }) => {
  await app.open('#/equipamentos/novo');
  await expect(page).toHaveURL(/#\/equipamentos$/);
  await expect(app.button(/^Novo equipamento/)).toBeDisabled();
  await app.button('Sobre os equipamentos').click();
  await expect(app.text(/Em breve, você poderá cadastrar/)).toBeVisible();
});

test('a tela Sobre leva às referências', async ({ app }) => {
  await app.open('#/sobre');
  await app.button('Ver todas as 14 referências').click();
  await expect(app.text(/VAZ, C\. M\. P\./)).toBeAttached();
});
