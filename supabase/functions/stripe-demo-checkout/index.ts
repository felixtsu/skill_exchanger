import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { verifyDemoCheckoutToken } from "../_shared/demo_checkout_token.ts";

function htmlResponse(body: string, status = 200): Response {
  return new Response(body, {
    status,
    headers: {
      "content-type": "text/html; charset=utf-8",
      "cache-control": "no-store",
      "x-content-type-options": "nosniff",
    },
  });
}

function escapeHtml(value: string): string {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}

function money(amount: number, currency: string): string {
  return new Intl.NumberFormat("en-HK", {
    style: "currency",
    currency: currency.toUpperCase(),
  }).format(amount / 100);
}

async function markDemoPaid(
  supabaseUrl: string,
  serviceRoleKey: string,
  orderId: string,
): Promise<string | null> {
  const supabase = createClient(supabaseUrl, serviceRoleKey);
  const { error } = await supabase.rpc("stripe_mark_order_paid", {
    p_order_id: orderId,
    p_checkout_session_id: `cs_demo_${orderId}`,
    p_payment_intent_id: `pi_demo_${orderId}`,
    p_payment_status: "paid",
  });
  return error?.message ?? null;
}

Deno.serve(async (req) => {
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const siteUrl = Deno.env.get("SITE_URL") ?? "https://web-six-black-33.vercel.app";

  if (!supabaseUrl || !serviceRoleKey) {
    return htmlResponse("<h1>Demo Checkout 尚未設定</h1>", 500);
  }

  const url = new URL(req.url);
  const token = url.searchParams.get("token") ?? "";
  const payload = await verifyDemoCheckoutToken(token, serviceRoleKey);
  if (!payload) {
    return htmlResponse("<h1>此 Demo Checkout 連結已過期。</h1>", 401);
  }

  const orderId = url.searchParams.get("order_id") ?? payload.order_id;
  if (orderId !== payload.order_id) {
    return htmlResponse("<h1>Demo Checkout 連結無效。</h1>", 401);
  }

  if (req.method === "GET") {
    const error = await markDemoPaid(supabaseUrl, serviceRoleKey, orderId);
    if (error) return htmlResponse(`<h1>付款失敗</h1><p>${escapeHtml(error)}</p>`, 500);
    return Response.redirect(`${siteUrl}/#/orders/${orderId}?stripe=success`, 303);
  }

  if (req.method === "POST") {
    const error = await markDemoPaid(supabaseUrl, serviceRoleKey, orderId);
    if (error) return htmlResponse(`<h1>付款失敗</h1><p>${escapeHtml(error)}</p>`, 500);
    return Response.redirect(`${siteUrl}/#/orders/${orderId}?stripe=success`, 303);
  }

  if (req.method !== "GET") {
    return htmlResponse("<h1>不支援此操作</h1>", 405);
  }

  const title = escapeHtml(url.searchParams.get("title") ?? `訂單 ${orderId.slice(0, 8)}`);
  const amount = Number(url.searchParams.get("amount") ?? "0");
  const currency = url.searchParams.get("currency") ?? "HKD";

  return htmlResponse(`<!doctype html>
<html lang="zh-Hant">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Stripe Demo Checkout</title>
    <style>
      :root { color-scheme: light; font-family: Inter, ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }
      body { margin: 0; min-height: 100vh; display: grid; place-items: center; background: #f6f8fb; color: #172033; }
      main { width: min(420px, calc(100vw - 32px)); background: white; border: 1px solid #d9e0ea; border-radius: 8px; box-shadow: 0 24px 70px rgba(30, 42, 62, .14); overflow: hidden; }
      header { padding: 22px 24px; border-bottom: 1px solid #e7ecf3; display: flex; align-items: center; gap: 12px; }
      .mark { width: 34px; height: 34px; border-radius: 7px; background: #635bff; color: white; display: grid; place-items: center; font-weight: 800; letter-spacing: .2px; }
      section { padding: 24px; }
      h1 { font-size: 20px; line-height: 1.25; margin: 0 0 10px; }
      .amount { font-size: 30px; font-weight: 760; margin: 0 0 22px; }
      .field { border: 1px solid #cfd7e3; border-radius: 6px; padding: 12px 14px; margin-bottom: 10px; color: #415066; background: #fbfcfe; }
      button { width: 100%; height: 46px; border: 0; border-radius: 6px; background: #635bff; color: white; font-size: 15px; font-weight: 700; cursor: pointer; }
      p { margin: 16px 0 0; color: #66758c; font-size: 13px; line-height: 1.5; }
      code { color: #39465d; }
    </style>
  </head>
  <body>
    <main>
      <header><div class="mark">S</div><strong>Stripe Demo Checkout</strong></header>
      <section>
        <h1>${title}</h1>
        <div class="amount">${escapeHtml(money(amount, currency))}</div>
        <div class="field">卡號&nbsp;&nbsp;<code>4242 4242 4242 4242</code></div>
        <div class="field">到期日&nbsp;&nbsp;<code>12 / 34</code>&nbsp;&nbsp;&nbsp; CVC&nbsp;&nbsp;<code>123</code></div>
        <form method="post">
          <button type="submit">以 Demo 模式付款</button>
        </form>
        <p>這是 workshop sandbox 模擬付款，不會產生真實交易。</p>
      </section>
    </main>
  </body>
</html>`);
});
