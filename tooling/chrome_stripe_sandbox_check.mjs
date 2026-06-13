import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const { chromium } = require(
  '/Users/clawcubic/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright',
);

const chromePath = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const context = await chromium.launchPersistentContext(`/tmp/pro-marketplace-stripe-${Date.now()}`, {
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
  const path = `/tmp/pro-marketplace-stripe-${name}.png`;
  await page.screenshot({ path, fullPage: true });
  console.log(`${name}=${path} url=${page.url()}`);
}

async function click(x, y, label, waitMs = 1800) {
  console.log(`click ${label} @ ${x},${y}`);
  await page.mouse.click(x, y);
  await page.waitForTimeout(waitMs);
}

async function fillFirst(candidates, value) {
  for (const locator of candidates) {
    try {
      const count = await locator.count();
      if (count > 0) {
        await locator.first().fill(value, { timeout: 4000 });
        return true;
      }
    } catch (_) {
      // Try the next selector.
    }
  }
  return false;
}

await page.goto(`https://web-six-black-33.vercel.app/?stripecheck=${Date.now()}#/login`, {
  waitUntil: 'load',
  timeout: 30000,
});
await page.waitForTimeout(6000);
await shot('01-login');

await click(950, 596, 'Demo dual role');
await page.waitForTimeout(6000);
await shot('02-home');

await click(300, 245, 'Demo self listing');
await page.waitForTimeout(2500);
await shot('03-listing');

await click(640, 782, 'place order', 5000);
await shot('04-orders');

await click(240, 160, 'pending order');
await page.waitForTimeout(2500);
await shot('05-order-created');

await click(640, 748, 'pay order', 10000);
await shot('06-after-pay-click');

const checkoutUrl = page.url();
console.log(`CHECKOUT_URL=${checkoutUrl}`);
if (!checkoutUrl.includes('checkout.stripe.com')) {
  console.log('RESULT=not_stripe_checkout');
  await context.close();
  process.exit(2);
}

await page.waitForTimeout(4000);

const filledCard = await fillFirst([
  page.getByLabel('Card number'),
  page.getByPlaceholder('1234 1234 1234 1234'),
  page.locator('input[name="cardNumber"]'),
  page.locator('input[autocomplete="cc-number"]'),
], '4242424242424242');

const filledExpiry = await fillFirst([
  page.getByLabel('Expiration'),
  page.getByLabel('Expiry'),
  page.getByPlaceholder('MM / YY'),
  page.locator('input[name="cardExpiry"]'),
  page.locator('input[autocomplete="cc-exp"]'),
], '1234');

const filledCvc = await fillFirst([
  page.getByLabel('CVC'),
  page.getByLabel('Security code'),
  page.getByPlaceholder('CVC'),
  page.locator('input[name="cardCvc"]'),
  page.locator('input[autocomplete="cc-csc"]'),
], '123');

await fillFirst([
  page.getByLabel('Cardholder name'),
  page.getByLabel('Name on card'),
  page.locator('input[autocomplete="cc-name"]'),
], 'Demo Buyer');

await shot('07-stripe-filled');
console.log(`STRIPE_FIELDS card=${filledCard} expiry=${filledExpiry} cvc=${filledCvc}`);

if (!(filledCard && filledExpiry && filledCvc)) {
  console.log('RESULT=stripe_checkout_reached_but_fields_not_filled');
  await context.close();
  process.exit(3);
}

const payButton = page.getByRole('button').filter({ hasText: 'Pay' });
if (await payButton.count()) {
  await payButton.first().click();
} else {
  await click(640, 790, 'fallback Stripe pay button', 0);
}

await page.waitForTimeout(15000);
await shot('08-after-stripe-submit');

if (!page.url().includes('web-six-black-33.vercel.app')) {
  console.log('RESULT=stripe_submitted_but_no_app_redirect');
  await context.close();
  process.exit(4);
}

await click(800, 850, 'orders tab after Stripe redirect', 4000);
await shot('09-orders-after-stripe');
console.log('RESULT=stripe_checkout_completed');
await context.close();
