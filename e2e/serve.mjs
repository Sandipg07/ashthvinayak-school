// Static file server for the Flutter Web build used by the Playwright suite.
// It builds `build/web` on first use when the bundle is missing.
import { createReadStream, existsSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';

const here = fileURLToPath(new URL('.', import.meta.url));
const projectRoot = normalize(join(here, '..'));
const webRoot = join(projectRoot, 'build', 'web');
// An empty or invalid PORT variable must not turn into port 0 (a random port).
const port = Number.parseInt(process.env.PORT ?? '', 10) || 4173;

if (!existsSync(join(webRoot, 'index.html'))) {
  console.log('build/web is missing. Running flutter build web --release ...');
  execFileSync('flutter', ['build', 'web', '--release'], {
    cwd: projectRoot,
    stdio: 'inherit',
    shell: process.platform === 'win32',
  });
}

const contentTypes = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.bin': 'application/octet-stream',
};

createServer((request, response) => {
  const requested = decodeURIComponent((request.url ?? '/').split('?')[0]);
  const relative = requested === '/' ? '/index.html' : requested;
  const filePath = normalize(join(webRoot, relative));
  if (!filePath.startsWith(webRoot) || !existsSync(filePath) || !statSync(filePath).isFile()) {
    response.writeHead(404, { 'content-type': 'text/plain' });
    response.end('Not found');
    return;
  }
  response.writeHead(200, {
    'content-type': contentTypes[extname(filePath)] ?? 'application/octet-stream',
    'cache-control': 'no-store',
    // Enables shared array buffer friendly threads when the build requests them.
    'cross-origin-opener-policy': 'same-origin',
    'cross-origin-embedder-policy': 'credentialless',
  });
  createReadStream(filePath).pipe(response);
}).listen(port, '127.0.0.1', () => {
  console.log(`Flutter web bundle served at http://127.0.0.1:${port}`);
});
