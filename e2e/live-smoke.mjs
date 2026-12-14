import { chromium } from 'playwright';

const url = process.argv[2] || process.env.LIVE_URL;
if (!url) {
  console.error('usage: node live-smoke.mjs <url>');
  process.exit(1);
}

const errors = [];
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
page.on('console', (message) => {
  if (message.type() === 'error') errors.push(message.text());
});
page.on('pageerror', (error) => errors.push('pageerror: ' + error.message));
page.on('requestfailed', (request) => {
  errors.push('requestfailed: ' + request.url() + ' ' + (request.failure()?.errorText ?? ''));
});

await page.goto(url, { waitUntil: 'load', timeout: 90000 });
await page
  .waitForFunction(() => !!document.querySelector('flutter-view, flt-glass-pane'), { timeout: 60000 })
  .catch(() => {});
await page.evaluate(() => {
  document.querySelector('flt-semantics-placeholder')?.click();
});
await page.waitForTimeout(2500);

const title = await page.title();
const text = await page.evaluate(() =>
  document.body.innerText.replace(/\s+/g, ' ').trim().slice(0, 500),
);
const hasView = await page.evaluate(
  () => !!document.querySelector('flutter-view, flt-glass-pane'),
);

let demoText = '';
if (process.argv.includes('--demo')) {
  await page.getByRole('button', { name: 'View demo' }).click();
  await page.waitForTimeout(2500);
  demoText = await page.evaluate(() =>
    document.body.innerText.replace(/\s+/g, ' ').trim().slice(0, 500),
  );
}

await page.screenshot({ path: 'live-smoke.png' });

console.log(
  JSON.stringify(
    { url, title, hasView, text, demoText, errors: errors.slice(0, 12) },
    null,
    2,
  ),
);
await browser.close();
