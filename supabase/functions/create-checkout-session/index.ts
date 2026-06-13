import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";
import { signDemoCheckoutToken } from "../_shared/demo_checkout_token.ts";

type OrderRow = {
  id: string;
  guest_id: string;
  status: string;
  price_cents: number;
  listing_id: string;
  listings: null | { title: string; currency: string | null };
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "不支援此操作" }, 405);
  }

  const stripeSecretKey = Deno.env.get("STRIPE_SECRET_KEY");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const siteUrl = Deno.env.get("SITE_URL") ?? "https://web-six-black-33.vercel.app";

  if (!supabaseUrl || !supabaseAnonKey) {
    return jsonResponse({ error: "缺少 Supabase function secrets" }, 500);
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) {
    return jsonResponse({ error: "缺少登入授權資料" }, 401);
  }

  const { order_id } = await req.json().catch(() => ({ order_id: null }));
  if (!order_id) {
    return jsonResponse({ error: "缺少 order_id" }, 400);
  }

  const supabase = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authHeader } },
  });

  const { data: userData, error: userError } = await supabase.auth.getUser();
  if (userError || !userData.user) {
    return jsonResponse({ error: "Supabase 登入狀態無效" }, 401);
  }

  const { data, error } = await supabase
    .from("orders")
    .select("id, guest_id, status, price_cents, listing_id, listings:listing_id(title, currency)")
    .eq("id", order_id)
    .single();

  if (error || !data) {
    return jsonResponse({ error: "找不到訂單，或你沒有權限查看" }, 404);
  }

  const order = data as unknown as OrderRow;
  if (order.guest_id !== userData.user.id) {
    return jsonResponse({ error: "只有買家可以付款" }, 403);
  }

  if (order.status !== "created") {
    return jsonResponse({ error: `訂單狀態為 ${order.status}，暫時不能付款` }, 409);
  }

  const title = order.listings?.title ?? `訂單 ${order.id.slice(0, 8)}`;

  if (!stripeSecretKey) {
    if (!serviceRoleKey) {
      return jsonResponse({ error: "缺少 demo checkout 簽署 secret" }, 500);
    }

    const expiresAt = Math.floor(Date.now() / 1000) + 15 * 60;
    const token = await signDemoCheckoutToken(
      { order_id: order.id, exp: expiresAt },
      serviceRoleKey,
    );
    const demoUrl = new URL(`${supabaseUrl}/functions/v1/stripe-demo-checkout`);
    demoUrl.searchParams.set("order_id", order.id);
    demoUrl.searchParams.set("title", title);
    demoUrl.searchParams.set("amount", String(order.price_cents));
    demoUrl.searchParams.set("currency", order.listings?.currency ?? "HKD");
    demoUrl.searchParams.set("token", token);

    return jsonResponse({
      id: `cs_demo_${order.id}`,
      url: demoUrl.toString(),
      mode: "demo",
    });
  }

  const params = new URLSearchParams();
  params.set("mode", "payment");
  params.set("success_url", `${siteUrl}/#/orders/${order.id}?stripe=success`);
  params.set("cancel_url", `${siteUrl}/#/orders/${order.id}?stripe=cancelled`);
  params.set("client_reference_id", order.id);
  params.set("metadata[order_id]", order.id);
  params.set("line_items[0][quantity]", "1");
  params.set("line_items[0][price_data][currency]", (order.listings?.currency ?? "hkd").toLowerCase());
  params.set("line_items[0][price_data][unit_amount]", String(order.price_cents));
  params.set("line_items[0][price_data][product_data][name]", title);
  if (userData.user.email) {
    params.set("customer_email", userData.user.email);
  }

  const stripeRes = await fetch("https://api.stripe.com/v1/checkout/sessions", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${stripeSecretKey}`,
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: params,
  });

  const session = await stripeRes.json();
  if (!stripeRes.ok) {
    return jsonResponse({ error: "建立 Stripe Checkout 失敗", detail: session }, 502);
  }

  return jsonResponse({
    id: session.id,
    url: session.url,
  });
});
