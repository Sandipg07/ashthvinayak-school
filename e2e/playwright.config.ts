import { defineConfig, devices } from '@playwright/test';

/**
 * Flutter Web renders its UI into a canvas. The specs click the
 * "Enable accessibility" placeholder first, then work with the semantics tree
 * that Flutter writes into the DOM.
 */
export default defineConfig({
  testDir: './tests',
  timeout: 180_000,
  expect: { timeout: 20_000 },
  fullyParallel: false,
  workers: 1,
  retries: 0,
  reporter: [['list'], ['html', { open: 'never' }]],
  use: {
    baseURL: 'http://127.0.0.1:4173',
    // Trace files fail to flush on some Windows setups, which turns a passing
    // test into a close() error. Keep screenshots for failures only.
    trace: 'off',
    screenshot: 'only-on-failure',
    video: 'off',
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'], viewport: { width: 1440, height: 900 } },
    },
  ],
  webServer: {
    command: 'node serve.mjs',
    url: 'http://127.0.0.1:4173',
    reuseExistingServer: true,
    timeout: 120_000,
  },
});
