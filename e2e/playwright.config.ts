import { defineConfig } from 'playwright/test';

import { basePathOf, buildFolder } from './support/server.ts';

/**
 * `web` é o build publicado. `web-preview` é o mesmo app com o cadastro de
 * equipamento, o Google Drive e as imagens de satélite liberados.
 */
const builds = [
  { name: 'publicado', folder: 'web', port: 8201, testIgnore: /novo-equipamento|drive|satelite/ },
  { name: 'previa', folder: 'web-preview', port: 8202, testMatch: /novo-equipamento|drive|satelite/ },
] as const;

const urlOf = ({ folder, port }: (typeof builds)[number]): string =>
  `http://localhost:${port}${basePathOf(buildFolder(folder))}`;

export default defineConfig({
  testDir: 'tests',
  timeout: 45_000,
  expect: { timeout: 8_000 },
  fullyParallel: true,
  forbidOnly: process.env.CI !== undefined,
  workers: 4,
  reporter: process.env.CI === undefined ? 'list' : [['list'], ['html', { open: 'never' }]],
  use: {
    viewport: { width: 390, height: 844 },
    locale: 'pt-BR',
    timezoneId: 'America/Sao_Paulo',
    geolocation: { latitude: -22.7251, longitude: -47.6493, accuracy: 3 },
    permissions: ['geolocation'],
    contextOptions: { reducedMotion: 'reduce' },
    screenshot: 'only-on-failure',
    trace: 'retain-on-failure',
  },
  projects: builds.map(({ name, folder, port, ...filter }) => ({
    name,
    ...filter,
    use: { baseURL: urlOf({ name, folder, port, ...filter } as (typeof builds)[number]) },
  })),
  webServer: builds.map((build) => ({
    command: `node --experimental-strip-types support/start.ts ${build.folder} ${build.port}`,
    url: urlOf(build),
    reuseExistingServer: process.env.CI === undefined,
  })),
});
