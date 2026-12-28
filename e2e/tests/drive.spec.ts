import type { Page } from 'playwright/test';

import { expect, test } from '../support/app.ts';

type Call = { readonly method: string; readonly path: string; readonly body: unknown };

/** Troca o login, o Drive e o Sheets por versões simuladas. */
const fakeGoogle = async (page: Page): Promise<readonly Call[]> => {
  const calls: Call[] = [];
  await page.route('https://accounts.google.com/gsi/client', (route) =>
    route.fulfill({
      contentType: 'text/javascript',
      body: `
        window.google = { accounts: { oauth2: {
          initTokenClient: ({ callback, scope }) => ({
            requestAccessToken: () => setTimeout(() => callback({ access_token: 'chave', scope })),
          }),
        } } };
        window.onGoogleLibraryLoad();
      `,
    }),
  );
  await page.route(/googleapis\.com/, async (route) => {
    const request = route.request();
    const { pathname } = new URL(request.url());
    calls.push({ method: request.method(), path: pathname, body: request.postDataJSON() });
    const reply = (): unknown => {
      if (pathname.endsWith('/about')) return { user: { emailAddress: 'produtor@example.com' } };
      if (pathname.endsWith('/files')) {
        return request.method() === 'GET' ? { files: [] } : { id: 'novo' };
      }
      return { sheets: [{ properties: { sheetId: 0, title: 'Página1' } }] };
    };
    await route.fulfill({
      json: reply(),
      headers: { 'access-control-allow-origin': '*', 'access-control-allow-headers': '*' },
    });
  });
  return calls;
};

test.use({ allowedHosts: /^localhost$|\.googleapis\.com$|^accounts\.google\.com$/ });

test('entra no Google e cria a planilha do talhão', async ({ app, page }) => {
  const external: string[] = [];
  page.on('request', (request) => {
    if (!request.url().includes('localhost')) external.push(request.url());
  });
  const calls = await fakeGoogle(page);
  await app.open();
  await app.loadExamples();
  await app.section('Exportar').click();
  expect(external.filter((url) => url.startsWith('http'))).toEqual([]);

  await app.radio('Google Drive').click();
  await app.button('Entrar e enviar para o Drive').click();
  await expect(app.text('produtor@example.com')).toBeVisible();
  await expect(app.toast(/Salvo em Meu Drive/)).toBeVisible();

  const created = calls
    .filter(({ method, path }) => method === 'POST' && path.endsWith('/files'))
    .map(({ body }) => (body as { name: string }).name);
  expect(created).toEqual(['stolfapp', 'Talhão 3 (exemplo)']);
});
