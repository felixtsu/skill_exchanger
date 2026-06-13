import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const { chromium } = require(
  '/Users/clawcubic/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright',
);

const chromePath = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const appUrl = 'https://web-six-black-33.vercel.app/?fresh=20260613c#/login';

const context = await chromium.launchPersistentContext('/tmp/pro-marketplace-chrome-test', {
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

try {
  const page = context.pages()[0] || await context.newPage();
  page.on('console', (msg) => console.log(`[console:${msg.type()}] ${msg.text()}`));
  page.on('pageerror', (err) => console.log(`[pageerror] ${err.message}`));
  await page.goto(appUrl, { waitUntil: 'load', timeout: 30000 });
  await page.waitForTimeout(8000);
  await page.screenshot({ path: '/tmp/pro-marketplace-chrome-smoke.png', fullPage: true });
  const info = await page.evaluate(() => ({
    url: location.href,
    title: document.title,
    bodyText: document.body.innerText,
    semanticsText: document.querySelector('flt-semantics-host')?.innerText ?? '',
    bodyLength: document.body.innerHTML.length,
    glassChildren: document.querySelector('flt-glass-pane')?.children.length ?? null,
    canvasCount: document.querySelectorAll('canvas').length,
  }));
  console.log(JSON.stringify(info, null, 2));
  console.log('screenshot=/tmp/pro-marketplace-chrome-smoke.png');
} finally {
  await context.close();
}
