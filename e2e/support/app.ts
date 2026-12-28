import { expect, test as base, type Locator, type Page } from 'playwright/test';

export type Section = 'Coletar' | 'Relatórios' | 'Equipamentos' | 'Exportar' | 'Sobre';

/** Leituras de um ponto cujo perfil é 0,5 · 1,9 · 3,7 · 5,5 MPa. */
export const sampleDepths = ['6', '10', '12,5', '14,5', '16', '17,5', '18,5', '20', '21,5', '23'];

/** Ações de quem usa o app, pelos nomes que o leitor de tela fala. */
export class StolfApp {
  constructor(readonly page: Page) {}

  async open(hash = '#/coletar'): Promise<void> {
    await this.page.goto(`./${hash}`);
    await expect(this.section('Sobre')).toBeVisible({ timeout: 25_000 });
  }

  button(name: string | RegExp): Locator {
    return this.page.getByRole('button', { name, exact: true });
  }

  section(name: Section): Locator {
    return this.button(name);
  }

  radio(name: string | RegExp): Locator {
    return this.page.getByRole('radio', { name, exact: true });
  }

  /**
   * Texto na tela. Ignora os anúncios para leitores de tela, que o Flutter
   * apaga depois de 300 ms e que um teste lento não chega a ver.
   */
  text(value: string | RegExp): Locator {
    return this.page.locator('flt-semantics-host').getByText(value).first();
  }

  /** Aviso curto no rodapé. */
  toast(value: RegExp): Locator {
    return this.page.locator('flt-semantics-host').getByLabel(value);
  }

  /**
   * O Flutter troca o campo da árvore de acessibilidade por um de verdade
   * quando ele recebe o foco. Digitar antes disso perde as letras.
   */
  async type(label: string, value: string): Promise<void> {
    const field = this.page.getByLabel(new RegExp(`^${RegExp.escape(label)}`));
    await expect(async () => {
      await field.click({ timeout: 2_000 });
      await field.fill(value, { timeout: 2_000 });
      await expect(field).toHaveValue(value, { timeout: 500 });
    }).toPass();
  }

  async register(depths: readonly string[]): Promise<void> {
    for (const depth of depths) {
      await this.type('Digitar profundidade em centímetros', depth);
      await this.button(/^Registrar/).click();
    }
  }

  async loadExamples(): Promise<void> {
    await this.section('Relatórios').click();
    await this.button('Ver com dados de exemplo').click();
    await expect(this.text('2 talhões · 28 pontos')).toBeVisible();
  }

  /**
   * Recarrega depois de `record` aparecer no banco do navegador. A gravação
   * termina uma fração de segundo depois de a tela mudar, e só um teste é
   * rápido o bastante para recarregar antes dela.
   */
  async reloadAfterSaving(record: RegExp): Promise<void> {
    await expect.poll(() => this.page.evaluate(readDatabase)).toMatch(record);
    await this.page.reload();
  }

  /**
   * Segura até ver a reação, como uma pessoa. Com tempo fixo, uma travada da
   * página durante o toque faz o Flutter ler um toque simples.
   */
  async longPress(target: Locator, reaction: Locator): Promise<void> {
    await target.hover();
    await this.page.mouse.down();
    await expect(reaction).toBeVisible();
    await this.page.mouse.up();
  }
}

/** Roda na página: tudo o que o app gravou, do mais antigo ao mais novo. */
async function readDatabase(): Promise<string> {
  const settled = <T>(request: IDBRequest<T>): Promise<T> =>
    new Promise((resolve, reject) => {
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
  const database = await settled(indexedDB.open('stolfapp'));
  try {
    const stores = [...database.objectStoreNames];
    const transaction = database.transaction(stores);
    const records = await Promise.all(stores.map((name) => settled(transaction.objectStore(name).getAll())));
    return JSON.stringify(records);
  } finally {
    database.close();
  }
}

declare global {
  interface RegExpConstructor {
    escape(text: string): string;
  }
}
RegExp.escape ??= (text) => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

export type Tile = { readonly zoom: number; readonly x: number; readonly y: number };

/** Quadro pedido. A Esri põe a linha antes da coluna; o OpenStreetMap, depois. */
export const tileOf = (url: string): Tile => {
  const { hostname, pathname } = new URL(url);
  const [zoom, second, third] = pathname.match(/\d+/g)!.slice(-3).map(Number) as [number, number, number];
  return hostname.endsWith('arcgis.com')
    ? { zoom, x: third, y: second }
    : { zoom, x: second, y: third };
};

/** Endereço sem os parâmetros, que podem levar a chave do mapa. */
const withoutQuery = (url: string): string => url.split('?')[0]!;

type Fixtures = { app: StolfApp; problems: string[]; allowedHosts: RegExp; tiles: string[] };

/** Para `allowedHosts`, nos testes que abrem o mapa. */
export const mapHosts = /^(localhost|tile\.openstreetmap\.org|ibasemaps-api\.arcgis\.com)$/;

/** Imagens do mapa. O fornecedor depende de o build ter ou não a chave da Esri. */
export const tileRequests = /^https:\/\/(tile\.openstreetmap\.org|ibasemaps-api\.arcgis\.com)\//;

const greenPixel = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkaPhfDwAEggJ/ZQ0mWQAAAABJRU5ErkJggg==',
  'base64',
);

/**
 * Todo teste falha se a página tiver erro de script, arquivo faltando ou
 * pedido a outro site: os dados do usuário não saem do aparelho. Os testes que
 * abrem o mapa liberam o fornecedor das imagens em `allowedHosts`.
 */
export const test = base.extend<Fixtures>({
  allowedHosts: [/^localhost$/, { option: true }],
  problems: [
    async ({ page, allowedHosts }, use) => {
      const problems: string[] = [];
      page.on('pageerror', (error) => problems.push(String(error)));
      page.on('request', (request) => {
        const { protocol, hostname } = new URL(request.url());
        if (protocol.startsWith('http') && !allowedHosts.test(hostname)) {
          problems.push(`pedido externo: ${withoutQuery(request.url())}`);
        }
      });
      page.on('response', (response) => {
        if (response.status() >= 400) problems.push(`${response.status()} ${withoutQuery(response.url())}`);
      });
      await use(problems);
      expect(problems).toEqual([]);
    },
    { auto: true },
  ],
  /** Endereço de cada imagem pedida pelo mapa. A resposta é sempre um quadro liso. */
  tiles: [
    async ({ context }, use) => {
      const tiles: string[] = [];
      await context.route(tileRequests, async (route) => {
        tiles.push(route.request().url());
        await route.fulfill({
          contentType: 'image/png',
          body: greenPixel,
          headers: { 'access-control-allow-origin': '*' },
        });
      });
      await use(tiles);
    },
    { auto: true },
  ],
  app: async ({ page }, use) => {
    await use(new StolfApp(page));
  },
});

export { expect };
