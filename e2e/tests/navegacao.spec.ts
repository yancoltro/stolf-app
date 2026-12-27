import { expect, test, type Section } from '../support/app.ts';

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

test('o cadastro de equipamento ainda não está liberado', async ({ app, page }) => {
  await app.open('#/equipamentos/novo');
  await expect(page).toHaveURL(/#\/equipamentos$/);
  await expect(app.button(/^Novo equipamento/)).toBeDisabled();
});

test('a tela Sobre leva às referências', async ({ app }) => {
  await app.open('#/sobre');
  await app.button('Ver todas as 14 referências').click();
  await expect(app.text(/VAZ, C\. M\. P\./)).toBeAttached();
});
