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

  if (
    req.method === "GET" &&
    url.searchParams.get("settlement_strategy") === "external_seller"
  ) {
    return Response.redirect(
      `${siteUrl}/#/orders/${orderId}?payment=external_seller`,
      303,
    );
  }

  if (req.method === "POST") {
    const error = await markDemoPaid(supabaseUrl, serviceRoleKey, orderId);
    if (error) return htmlResponse(`<h1>付款失敗</h1><p>${escapeHtml(error)}</p>`, 500);
    return Response.redirect(`${siteUrl}/#/orders/${orderId}?stripe=success`, 303);
  }

  if (req.method !== "GET") {
    return htmlResponse("<h1>不支援此操作</h1>", 405);
  }

  const demoPage = new URL(`${siteUrl}/demo-checkout.html`);
  for (const [key, value] of url.searchParams.entries()) {
    demoPage.searchParams.set(key, value);
  }
  demoPage.searchParams.set(
    "function_url",
    `${supabaseUrl}/functions/v1/stripe-demo-checkout`,
  );
  return Response.redirect(demoPage.toString(), 303);
});
