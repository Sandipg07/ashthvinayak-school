import { expect, test } from '@playwright/test';

import { enableSemantics, openDemoWorkspace, openModule } from '../helpers';

test('landing page offers sign in, sign up and the demo', async ({ page }) => {
  await page.goto('/');
  await enableSemantics(page);

  await expect(page).toHaveTitle('ASHTHVINAYAK INTERNATIONAL SCHOOL');
  await expect(
    page.getByText('Complete School Management System for Modern Indian Schools').first(),
  ).toBeVisible();
  await expect(page.getByText('CBSE & ICSE Exam Management').first()).toBeVisible();
  await expect(page.getByRole('button', { name: 'Sign In' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Sign Up' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'View demo' })).toBeVisible();
});

test('the demo workspace opens from the landing page', async ({ page }) => {
  await openDemoWorkspace(page);

  await expect(page.getByText('Good morning, School Admin').first()).toBeVisible();
  await expect(page.getByText('Total students').first()).toBeVisible();
  await expect(page.getByText('1,284').first()).toBeVisible();
  await expect(page.getByRole('button', { name: 'Quick action' })).toBeVisible();
  // The date button shows the real current date, not a fixed sample date.
  const today = new Date();
  const day = `${today.getDate()} ${today.toLocaleString('en-GB', { month: 'short' })} ${today.getFullYear()}`;
  await expect(page.getByRole('button', { name: day })).toBeVisible();
});

test('every sidebar module opens with its own content', async ({ page }) => {
  test.setTimeout(240_000);
  await openDemoWorkspace(page);

  const modules: Array<[string, string]> = [
    ['Students', 'Student records and guardian contacts'],
    ['Admissions', 'Review applications and required documents'],
    ['Attendance', 'Record today’s attendance by class'],
    ['Academics', 'Subjects, timetable, examinations and class assignments'],
    ['Fees', 'Review balances and record school fee payments'],
    ['Reports', 'Enrollment, attendance, admissions and fee collection'],
    ['Library', 'Catalogue, issue and return records'],
    ['Transport', 'Fleet, routes, stops and student allocation'],
    ['Inventory', 'Stock levels, reorder alerts and movements'],
    ['Visitors & gate', 'Check-in, host details and gate passes'],
    ['Announcements', 'School notices, audiences and publication status'],
  ];

  for (const [name, subtitle] of modules) {
    await openModule(page, name, subtitle);
  }
});

test('module search opens the matching workspace', async ({ page }) => {
  await openDemoWorkspace(page);

  const search = page.locator('input[aria-label="Search modules..."]');
  await search.click();
  await search.fill('library');
  // Flutter rebuilds the semantics input after a fill, so send the key to the page.
  await page.keyboard.press('Enter');

  await expect(page.getByText('Catalogue, issue and return records').first()).toBeVisible({
    timeout: 30_000,
  });
  await expect(page.getByText('Opened Library.').first()).toBeVisible();
});

test('students grade filter narrows the demo list', async ({ page }) => {
  await openDemoWorkspace(page);
  await openModule(page, 'Students', 'Student records and guardian contacts');

  await expect(page.getByText('8 students').first()).toBeVisible();
  await page.getByRole('button', { name: 'All grades' }).click();
  await page.getByRole('menuitem', { name: 'Grade 6', exact: true }).click();

  await expect(page.getByText('1 students').first()).toBeVisible();
  await expect(page.getByText('Aarav Patel').first()).toBeVisible();
  await expect(page.getByText('Meera Shah')).toHaveCount(0);
});

test('a stock movement updates the inventory quantity', async ({ page }) => {
  await openDemoWorkspace(page);
  await openModule(page, 'Inventory', 'Stock levels, reorder alerts and movements');

  await expect(page.locator('[aria-label*="42 reams"]')).toHaveCount(1);

  await page.getByRole('button', { name: 'Movement' }).first().click();
  await page.locator('input[aria-label="Quantity"]').fill('5');
  await page.locator('input[aria-label="Reference"]').fill('PO-2027-001');
  await page.getByRole('button', { name: 'Save' }).click();

  await expect(page.getByText('Stock movement recorded.').first()).toBeVisible({
    timeout: 30_000,
  });
  await expect(page.locator('[aria-label*="47 reams"]')).toHaveCount(1);
});

test('an announcement draft can be published', async ({ page }) => {
  await openDemoWorkspace(page);
  await openModule(page, 'Announcements', 'School notices, audiences and publication status');

  await page.getByRole('button', { name: 'New announcement' }).click();
  await page.getByRole('textbox', { name: 'Title', exact: true }).fill('Playwright parent meeting');
  // The multiline field only keeps text that arrives as keystrokes.
  await page.getByRole('textbox', { name: 'Message', exact: true }).click();
  await page.keyboard.type('A parent meeting is scheduled for Saturday at 10:00.');
  await expect(page.getByText('Write the message.')).toHaveCount(0);
  await page.getByRole('button', { name: 'Save' }).click();

  await expect(page.getByText('Draft saved. Publish it when ready.').first()).toBeVisible({
    timeout: 30_000,
  });
  await expect(page.getByText('Playwright parent meeting').first()).toBeVisible();

  await page.getByRole('button', { name: 'Publish' }).first().click();
  await expect(page.getByText('Announcement published to the in-app feed.').first()).toBeVisible({
    timeout: 30_000,
  });
});

test.describe('small screen', () => {
  test.use({ viewport: { width: 390, height: 844 } });

  test('the drawer opens modules on a phone size screen', async ({ page }) => {
    await openDemoWorkspace(page);

    await page.getByRole('button', { name: /navigation menu/i }).click();
    await page.getByRole('button', { name: 'Library', exact: true }).click();

    await expect(page.getByText('Catalogue, issue and return records').first()).toBeVisible({
      timeout: 30_000,
    });
  });
});
