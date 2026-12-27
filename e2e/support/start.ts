import { buildFolder, serve } from './server.ts';

const [, , build, port] = process.argv;
if (build === undefined || port === undefined) throw new Error('Uso: start.ts <build> <porta>');
await serve(() => buildFolder(build), Number(port));
