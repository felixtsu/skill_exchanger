import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const { chromium } = require(
  '/Users/clawcubic/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright',
);

const chromePath = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const context = await chromium.launchPersistentContext(`/tmp/pro-marketplace-chrome-flow-${Date.now()}`, {
  executablePath: chromePath,
  headless: false,
  viewport: { width: 1280, height: 900 },
  args: [
    '--no-first-run',
    '--disable-features=Translate',
    '--disable-crash-reporter',
    '--disable-breakpad',
  ],
});

const page = context.pages()[0] || await context.newPage();
page.on('console', (msg) => console.log(`[console:${msg.type()}] ${msg.text()}`));
page.on('pageerror', (err) => console.log(`[pageerror] ${err.message}`));

async function shot(name) {
  const path = `/tmp/pro-marketplace-${name}.png`;
  await page.screenshot({ path, fullPage: true });
  console.log(`${name}=${path} url=${page.url()}`);
}

async function click(x, y, label) {
  console.log(`click ${label} @ ${x},${y}`);
  await page.mouse.click(x, y);
  await page.waitForTimeout(1800);
}

await page.goto('https://web-six-black-33.vercel.app/?fresh=20260613d#/login', {
  waitUntil: 'load',
  timeout: 30000,
});
await page.waitForTimeout(6000);
await shot('01-login');

await click(950, 596, 'Demo dual role');
await page.waitForTimeout(6000);
await shot('02-after-login');

await click(300, 245, 'first listing card');
await page.waitForTimeout(2500);
await shot('03-listing-detail');

await click(640, 782, 'place order');
await page.waitForTimeout(5000);
await shot('04-order-created');

await click(240, 160, 'pending order card');
await page.waitForTimeout(2500);
await shot('05-order-detail-created');

await click(640, 748, 'pay order');
await page.waitForTimeout(8000);
await shot('06-checkout-page');
await shot('07-after-demo-payment');

await click(800, 850, 'orders tab after payment');
await page.waitForTimeout(4000);
await shot('08-orders-after-payment');

await click(240, 160, 'paid self order card');
await page.waitForTimeout(2500);
await shot('09-paid-order-detail');

await click(640, 789, 'start order');
await page.waitForTimeout(2500);
await shot('10-order-in-progress');

await click(640, 789, 'open deliver dialog');
await page.waitForTimeout(1500);
await shot('11-deliver-dialog');

await click(746, 553, 'submit deliverable');
await page.waitForTimeout(3000);
await shot('12-order-delivered');

await click(640, 748, 'accept delivery');
await page.waitForTimeout(3000);
await shot('13-order-completed');

await page.goto('https://web-six-black-33.vercel.app/#/payouts', { waitUntil: 'load', timeout: 30000 });
await page.waitForTimeout(5000);
await shot('14-payouts');

console.log('FLOW_DONE');
await context.close();
