import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";

type StripeCheckoutSession = {
  id: string;
  client_reference_id?: string | null;
  metadata?: { order_id?: string } | null;
  payment_intent?: string | null | { id: string };
  payment_status?: string | null;
};

type StripeAccount = {
  id: string;
  charges_enabled?: boolean;
  payouts_enabled?: boolean;
};

type StripeEvent = {
  type: string;
  data: {
    object: StripeCheckoutSession | StripeAccount;
  };
};

const encoder = new TextEncoder();

function bytesToHex(bytes: Uint8Array): string {
  return [...bytes].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

function parseStripeSignature(signature: string): { timestamp?: string; signatures: string[] } {
  const parts = signature.split(",");
  const signatures: string[] = [];
  let timestamp: string | undefined;

  for (const part of parts) {
    const [key, value] = part.split("=", 2);
    if (key === "t") timestamp = value;
    if (key === "v1" && value) signatures.push(value);
  }

  return { timestamp, signatures };
}

async function verifyStripeSignature(
  body: string,
  signatureHeader: string,
  webhookSecret: string,
): Promise<boolean> {
  const { timestamp, signatures } = parseStripeSignature(signatureHeader);
  if (!timestamp || signatures.length === 0) return false;

  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(webhookSecret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signedPayload = `${timestamp}.${body}`;
  const digest = await crypto.subtle.sign("HMAC", key, encoder.encode(signedPayload));
  const expected = bytesToHex(new Uint8Array(digest));

  return signatures.includes(expected);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "不支援此操作" }, 405);
  }

  const webhookSecret = Deno.env.get("STRIPE_WEBHOOK_SECRET");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!webhookSecret || !supabaseUrl || !serviceRoleKey) {
    return jsonResponse({ error: "缺少 webhook secrets" }, 500);
  }

  const signature = req.headers.get("stripe-signature");
  if (!signature) {
    return jsonResponse({ error: "缺少 Stripe signature" }, 400);
  }

  const body = await req.text();

  const isValid = await verifyStripeSignature(body, signature, webhookSecret);
  if (!isValid) {
    return jsonResponse({ error: "Stripe signature 無效" }, 400);
  }

  const event = JSON.parse(body) as StripeEvent;
  const supabase = createClient(supabaseUrl, serviceRoleKey);

  if (event.type === "checkout.session.completed") {
    const session = event.data.object as StripeCheckoutSession;
    const orderId = session.metadata?.order_id ?? session.client_reference_id;

    if (!orderId) {
      return jsonResponse({ error: "Stripe session missing order id" }, 400);
    }

    const { error } = await supabase.rpc("stripe_mark_order_paid", {
      p_order_id: orderId,
      p_checkout_session_id: session.id,
      p_payment_intent_id:
        typeof session.payment_intent === "string" ? session.payment_intent : session.payment_intent?.id ?? null,
      p_payment_status: session.payment_status ?? "paid",
    });

    if (error) {
      return jsonResponse({ error: "Failed to mark order paid", detail: error.message }, 500);
    }
  }

  if (event.type === "account.updated") {
    const account = event.data.object as StripeAccount;
    const payoutsEnabled = Boolean(account.payouts_enabled);
    const { error } = await supabase
      .from("profiles")
      .update({
        stripe_onboarding_status: payoutsEnabled ? "complete" : "pending",
        stripe_charges_enabled: Boolean(account.charges_enabled),
        stripe_payouts_enabled: payoutsEnabled,
      })
      .eq("stripe_account_id", account.id);

    if (error) {
      return jsonResponse({ error: "Failed to sync Stripe account", detail: error.message }, 500);
    }
  }

  return jsonResponse({ received: true });
});
