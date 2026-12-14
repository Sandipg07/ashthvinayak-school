import { expect, type Page } from '@playwright/test';

/**
 * Flutter Web paints into a canvas. It writes a DOM semantics tree only after
 * the hidden "Enable accessibility" placeholder is activated, so every test
 * does that first and then works with roles and text.
 */
export async function enableSemantics(page: Page) {
  await page.waitForSelector('flt-semantics-placeholder', { timeout: 90_000 });
  const nodes = await page.locator('flt-semantics-host flt-semantics').count();
  if (nodes === 0) {
    await page.locator('flt-semantics-placeholder').evaluate((element) => {
      element.dispatchEvent(
        new MouseEvent('click', { bubbles: true, cancelable: true, view: window }),
      );
    });
  }
  await page.waitForSelector('flt-semantics-host flt-semantics', { timeout: 30_000 });
}

/** Opens the release build and enters the labeled demo workspace. */
export async function openDemoWorkspace(page: Page) {
  await page.goto('/');
  await enableSemantics(page);
  // Narrow screens show the longer label for the same action.
  await page
    .getByRole('button', { name: /^(View demo|Explore the dashboard demo)$/ })
    .click();
  await expect(
    page.getByText('Here’s what’s happening at your school today.').first(),
  ).toBeVisible({ timeout: 60_000 });
}

/** Opens a sidebar module and checks its subtitle. */
export async function openModule(page: Page, name: string, subtitle: string) {
  await page.getByRole('button', { name, exact: true }).click();
  await expect(page.getByText(subtitle).first()).toBeVisible({ timeout: 30_000 });
}
