import { createServer } from 'node:http';
import { createGzip } from 'node:zlib';
import { createReadStream } from 'node:fs';
import { readFile, stat } from 'node:fs/promises';
import { extname, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { pipeline } from 'node:stream/promises';

const root = fileURLToPath(new URL('../preview', import.meta.url));
const port = Number(process.argv[2] ?? 4173);
if (!Number.isInteger(port) || port < 1024 || port > 65535) throw new Error('Use a port between 1024 and 65535.');

const types = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
};
const linkedSolar = JSON.parse(await readFile(resolve(root, 'data/solar.json'), 'utf8'));
const thumbnailsNeeded = new Set(linkedSolar.filter(({ v }) => !v).map(({ a }) => a));
const thumbnailCache = new Map();

async function thumbnails(url, response) {
  const ids = [...new Set((url.searchParams.get('ids') ?? '').split(','))];
  if (ids.length > 48 || ids.some((id) => !thumbnailsNeeded.has(id))) {
    response.writeHead(400).end();
    return;
  }
  const missing = ids.filter((id) => !thumbnailCache.has(id));
  if (missing.length) {
    const remote = await fetch(`https://thumbnails.roblox.com/v1/assets?assetIds=${missing.join(',')}&size=150x150&format=Png`, {
      signal: AbortSignal.timeout(8000),
    });
    if (remote.ok) {
      for (const item of (await remote.json()).data) {
        const id = String(item.targetId);
        if (item.state === 'Completed' && missing.includes(id) && /^https:\/\/[^/]+\.rbxcdn\.com\//i.test(item.imageUrl)) {
          thumbnailCache.set(id, item.imageUrl);
        }
      }
    }
  }
  response.writeHead(200, { 'Content-Type': types['.json'], 'Cache-Control': 'no-store' })
    .end(JSON.stringify(Object.fromEntries(ids.filter((id) => thumbnailCache.has(id)).map((id) => [id, thumbnailCache.get(id)]))));
}

const server = createServer(async (request, response) => {
  try {
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      response.writeHead(405, { Allow: 'GET, HEAD' }).end();
      return;
    }
    const url = new URL(request.url, 'http://localhost');
    if (url.pathname === '/thumbnails' && request.method === 'GET') {
      await thumbnails(url, response);
      return;
    }
    const path = resolve(root, '.' + decodeURIComponent(url.pathname === '/' ? '/index.html' : url.pathname));
    const extension = extname(path);
    if (!path.startsWith(root + sep) || !types[extension]) {
      response.writeHead(404).end();
      return;
    }
    const file = await stat(path);
    if (!file.isFile()) { response.writeHead(404).end(); return; }
    const compress = extension === '.json' && file.size > 10240 && /\bgzip\b/.test(request.headers['accept-encoding'] ?? '');
    response.writeHead(200, {
      'Content-Type': types[extension], 'Cache-Control': 'no-cache', 'X-Content-Type-Options': 'nosniff',
      ...(compress ? { 'Content-Encoding': 'gzip', Vary: 'Accept-Encoding' } : { 'Content-Length': file.size }),
    });
    if (request.method === 'HEAD') response.end();
    else if (compress) await pipeline(createReadStream(path), createGzip(), response);
    else await pipeline(createReadStream(path), response);
  } catch (error) {
    if (!response.headersSent) response.writeHead(error.code === 'ENOENT' ? 404 : 502).end();
    else if (!response.destroyed) response.destroy();
  }
});
server.listen(port, '127.0.0.1', () => console.log(`Monolith preview at http://127.0.0.1:${port}/`));
