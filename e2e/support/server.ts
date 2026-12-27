import { readFileSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import { createServer, type Server } from 'node:http';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const contentTypes: Readonly<Record<string, string>> = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.ttf': 'font/ttf',
  '.wav': 'audio/wav',
};

/** Pasta de um build, a partir da raiz do repositório. */
export const buildFolder = (name: string): string =>
  fileURLToPath(new URL(`../../build/${name}`, import.meta.url));

/** Caminho em que o build espera ser publicado, como `/stolf-app/`. */
export const basePathOf = (folder: string): string => {
  const html = readFileSync(path.join(folder, 'index.html'), 'utf8');
  const base = /<base href="([^"]+)">/.exec(html)?.[1];
  if (base === undefined) throw new Error(`Sem <base href> em ${folder}`);
  return base;
};

/** Servidor estático com o mesmo comportamento do GitHub Pages. */
export const serve = (currentFolder: () => string, port = 0): Promise<Server> => {
  const server = createServer(async (request, response) => {
    const folder = currentFolder();
    const base = basePathOf(folder);
    const { pathname } = new URL(request.url ?? '/', 'http://localhost');
    const file = decodeURIComponent(pathname.slice(base.length)) || 'index.html';
    const target = path.join(folder, file);
    if (!pathname.startsWith(base) || !target.startsWith(folder)) {
      response.writeHead(404).end();
      return;
    }
    try {
      const body = await readFile(target);
      const type = contentTypes[path.extname(target)] ?? 'application/octet-stream';
      response.writeHead(200, { 'content-type': type }).end(body);
    } catch {
      response.writeHead(404).end();
    }
  });
  return new Promise((resolve) => server.listen(port, () => resolve(server)));
};
