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

test('girar o tablet troca entre uma e duas colunas', async ({ app, page }) => {
  const boxOf = async (name: RegExp) => (await app.button(name).boundingBox())!;
  const upright = { width: 800, height: 1148 };
  await page.setViewportSize(upright);
  await app.open();
  await app.loadExamples();
  await expect(async () => {
    const [first, second] = [await boxOf(/^Talhão 3/), await boxOf(/^Várzea norte/)];
    expect(second.y).toBeGreaterThan(first.y + first.height);
    expect(second.x).toBe(first.x);
  }).toPass();

  await page.setViewportSize({ width: upright.height, height: upright.width });
  await expect(async () => {
    const [first, second] = [await boxOf(/^Talhão 3/), await boxOf(/^Várzea norte/)];
    expect(second.y).toBe(first.y);
    expect(second.x).toBeGreaterThan(first.x + first.width);
  }).toPass();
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

test.describe('relatório de um talhão no tablet', () => {
  test.use({ allowedHosts: mapHosts });

  test('em pé, o gráfico fica embaixo do mapa; deitado, ao lado', async ({ app, page }) => {
    const upright = { width: 800, height: 1148 };
    await page.setViewportSize(upright);
    await app.open();
    await app.loadExamples();
    await app.button(/^Talhão 3/).click();
    const boxes = async () => ({
      map: (await app.button('Configurar mapa').boundingBox())!,
      chart: (await app.button('Configurar gráfico').boundingBox())!,
    });
    await expect(async () => {
      const { map, chart } = await boxes();
      expect(chart.y).toBeGreaterThan(map.y + 200);
    }).toPass();

    await page.setViewportSize({ width: upright.height, height: upright.width });
    await expect(async () => {
      const { map, chart } = await boxes();
      expect(chart.x).toBeGreaterThan(map.x + 200);
      expect(Math.abs(chart.y - map.y)).toBeLessThan(60);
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
