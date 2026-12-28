import type { Page } from 'playwright/test';

import { expect, test, type StolfApp } from '../support/app.ts';

test.use({ hasTouch: true, isMobile: true });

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

  await page.reload();
  await expect(app.text('1 talhão · 12 pontos')).toBeVisible({ timeout: 25_000 });
  await expect(app.button(/^Baixada\./)).toBeVisible();
  await expect(app.button(/^Talhão 3/)).toBeHidden();
});

test('com o mouse também dá para deslizar um talhão', async ({ app, page }) => {
  await app.open();
  await app.loadExamples();
  const { x, y } = await centerOf(app, /^Talhão 3/);
  await page.mouse.move(x, y);
  await page.mouse.down();
  await page.mouse.move(x - 200, y, { steps: 8 });
  await page.mouse.up();
  await expect(app.button('Excluir')).toBeVisible();
});
