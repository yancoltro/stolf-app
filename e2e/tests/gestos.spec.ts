import type { Page } from 'playwright/test';

import { expect, mapHosts, test, type StolfApp } from '../support/app.ts';

test.use({ hasTouch: true, isMobile: true, allowedHosts: mapHosts });

type Position = { readonly x: number; readonly y: number };

/** Dedo de verdade: o mouse não troca de aba. */
async function swipe(page: Page, from: Position, dx: number): Promise<void> {
  const steps = 8;
  const session = await page.context().newCDPSession(page);
  const send = (type: 'touchStart' | 'touchMove' | 'touchEnd', touchPoints: Position[]) =>
    session.send('Input.dispatchTouchEvent', { type, touchPoints });
  await send('touchStart', [from]);
  for (let step = 1; step <= steps; step++) {
    await send('touchMove', [{ x: from.x + (dx * step) / steps, y: from.y }]);
  }
  await send('touchEnd', []);
  await session.detach();
}

const centerOf = async (app: StolfApp, name: RegExp): Promise<Position> => {
  const box = (await app.button(name).boundingBox())!;
  return { x: box.x + box.width / 2, y: box.y + box.height / 2 };
};

const middle: Position = { x: 195, y: 740 };

test('deslizar a tela segue a ordem do menu', async ({ app, page }) => {
  await app.open();
  for (const url of [/#\/relatorios$/, /#\/equipamentos$/, /#\/exportar$/, /#\/sobre$/]) {
    await swipe(page, middle, -250);
    await expect(page).toHaveURL(url);
  }
  await swipe(page, middle, 250);
  await expect(page).toHaveURL(/#\/exportar$/);
  await page.goBack();
  await expect(page).toHaveURL(/#\/sobre$/);
});

test('arrastar a haste para o lado continua na coleta', async ({ app, page }) => {
  await app.open();
  const rod = (await page.getByRole('slider').boundingBox())!;
  await swipe(page, { x: rod.x + rod.width - 8, y: rod.y + rod.height / 2 }, -90);
  await swipe(page, { x: rod.x + 8, y: rod.y + rod.height / 2 }, 250);
  await expect(page).toHaveURL(/#\/coletar$/);
  await expect(app.button(/^Registrar/)).toBeVisible();
});

test('deslizar um talhão edita ou exclui, e fica gravado', async ({ app, page }) => {
  await app.open();
  await app.loadExamples();

  await swipe(page, await centerOf(app, /^Várzea norte/), 220);
  await app.type('Nome do talhão', 'Baixada');
  await app.button('Salvar').click();
  await expect(app.button(/^Baixada\./)).toBeVisible();

  await swipe(page, await centerOf(app, /^Talhão 3/), -220);
  await expect(app.text(/2 coletas e 16 pontos/)).toBeVisible();
  await app.button('Excluir').click();
  await expect(app.text('1 talhão · 12 pontos')).toBeVisible();
  await expect(page).toHaveURL(/#\/relatorios$/);

  await app.reloadAfterSaving(/"deleted":1/);
  await expect(app.text('1 talhão · 12 pontos')).toBeVisible({ timeout: 25_000 });
  await expect(app.button(/^Baixada\./)).toBeVisible();
  await expect(app.button(/^Talhão 3/)).toBeHidden();
});

test('na lista de talhões, deslizar edita ou exclui o que não tem pontos', async ({ app, page }) => {
  const option = (name: string) => page.getByRole('radio', { name });
  const center = async (name: string): Promise<Position> => {
    const box = (await option(name).boundingBox())!;
    return { x: box.x + box.width / 2, y: box.y + box.height / 2 };
  };
  await app.open();
  for (const name of ['Baixada', 'Encosta']) {
    await app.button(/^Trocar talhão/).click();
    await app.type('Ou crie um novo talhão', name);
    await app.button('Criar').click();
    await expect(app.button(new RegExp(`^Trocar talhão. Atual: ${name}`))).toBeVisible();
  }

  await app.button(/^Trocar talhão/).click();
  await expect(option('Encosta, novo')).toBeChecked();
  await swipe(page, await center('Baixada, novo'), 220);
  await app.type('Nome do talhão', 'Várzea');
  await app.button('Salvar').click();
  await expect(option('Várzea, novo')).toBeVisible();

  await swipe(page, await center('Encosta, novo'), -220);
  await expect(app.text(/ainda não tem pontos/)).toBeVisible();
  await app.button('Excluir').click();
  await expect(option('Encosta, novo')).toBeHidden();
  await expect(option('Várzea, novo')).toBeChecked();

  // Com o mouse, um arraste rápido também não pode escolher o talhão.
  const { x, y } = await center('Talhão 1, novo');
  await page.mouse.move(x, y);
  await page.mouse.down();
  await page.mouse.move(x - 140, y, { steps: 2 });
  await page.mouse.up();
  await expect(app.text('Excluir Talhão 1?')).toBeVisible();
  await app.button('Cancelar').click();

  await app.reloadAfterSaving(/"deleted":1/);
  await expect(app.button(/^Trocar talhão. Atual: Várzea/)).toBeVisible({ timeout: 25_000 });
});

/**
 * O arraste começa e termina em cima do talhão, onde o navegador emite um
 * clique ao soltar. Rápido ou devagar, ele não pode abrir o relatório.
 */
for (const { pace, steps, pauseMs } of [
  { pace: 'rápido', steps: 2, pauseMs: 0 },
  { pace: 'devagar', steps: 8, pauseMs: 40 },
] as const) {
  test(`com o mouse também dá para deslizar um talhão, ${pace}`, async ({ app, page }) => {
    await app.open();
    await app.loadExamples();
    for (const [dx, action] of [[-140, 'Excluir'], [140, 'Salvar']] as const) {
      const { x, y } = await centerOf(app, /^Talhão 3/);
      await page.mouse.move(x, y);
      await page.mouse.down();
      for (let step = 1; step <= steps; step++) {
        await page.mouse.move(x + (dx * step) / steps, y);
        await page.waitForTimeout(pauseMs);
      }
      await page.mouse.up();
      await expect(app.button(action)).toBeVisible();
      await app.button('Cancelar').click();
      await expect(app.button(action)).toBeHidden();
    }
    await app.button(/^Talhão 3/).click();
    await expect(page).toHaveURL(/#\/relatorios\/./);
  });
}
