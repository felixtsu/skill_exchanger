import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";
import { stripeRequest } from "../_shared/stripe.ts";

type ProfileRow = {
  id: string;
  settlement_strategy: string;
  stripe_account_id: string | null;
  stripe_payouts_enabled: boolean;
};

type PayoutRow = {
  id: string;
  amount_cents: number;
  currency: string;
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  const stripeSecretKey = Deno.env.get("STRIPE_SECRET_KEY");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!stripeSecretKey || !supabaseUrl || !supabaseAnonKey || !serviceRoleKey) {
    return jsonResponse({ error: "Missing Stripe or Supabase secrets" }, 500);
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) {
    return jsonResponse({ error: "Missing Authorization header" }, 401);
  }

  const userClient = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData.user) {
    return jsonResponse({ error: "Invalid Supabase session" }, 401);
  }

  const serviceClient = createClient(supabaseUrl, serviceRoleKey);
  const { data: profile, error: profileError } = await serviceClient
    .from("profiles")
    .select("id, settlement_strategy, stripe_account_id, stripe_payouts_enabled")
    .eq("id", userData.user.id)
    .single();

  if (profileError || !profile) {
    return jsonResponse({ error: "Seller profile not found" }, 404);
  }

  const seller = profile as ProfileRow;
  if (seller.settlement_strategy !== "platform_transfer") {
    return jsonResponse({
      error: "This seller does not use the platform withdrawal ledger",
      code: "withdrawal_not_supported",
    }, 409);
  }

  if (!seller.stripe_account_id || !seller.stripe_payouts_enabled) {
    return jsonResponse({ error: "Stripe onboarding required", code: "requires_onboarding" }, 409);
  }

  const account = await stripeRequest(`/accounts/${seller.stripe_account_id}`, stripeSecretKey, { method: "GET" });
  const payoutsEnabled = Boolean(account.payouts_enabled);
  const chargesEnabled = Boolean(account.charges_enabled);
  await serviceClient
    .from("profiles")
    .update({
      stripe_onboarding_status: payoutsEnabled ? "complete" : "pending",
      stripe_charges_enabled: chargesEnabled,
      stripe_payouts_enabled: payoutsEnabled,
    })
    .eq("id", seller.id);

  if (!payoutsEnabled) {
    return jsonResponse({ error: "Stripe onboarding required", code: "requires_onboarding" }, 409);
  }

  const { data: payoutRows, error: payoutError } = await serviceClient
    .from("payouts")
    .select("id, amount_cents, currency")
    .eq("host_id", seller.id)
    .eq("status", "pending")
    .is("stripe_transfer_id", null);

  if (payoutError) {
    return jsonResponse({ error: "Failed to load available payouts", detail: payoutError.message }, 500);
  }

  const payouts = (payoutRows ?? []) as PayoutRow[];
  if (payouts.length === 0) {
    return jsonResponse({ error: "No available balance to withdraw", code: "no_available_balance" }, 409);
  }

  const currency = payouts[0].currency.toLowerCase();
  if (payouts.some((row) => row.currency.toLowerCase() !== currency)) {
    return jsonResponse({ error: "Mixed-currency withdrawals are not supported yet" }, 409);
  }

  const amount = payouts.reduce((sum, row) => sum + row.amount_cents, 0);
  const payoutIds = payouts.map((row) => row.id);

  const params = new URLSearchParams();
  params.set("amount", String(amount));
  params.set("currency", currency);
  params.set("destination", seller.stripe_account_id);
  params.set("metadata[seller_id]", seller.id);
  params.set("metadata[payout_ids]", payoutIds.join(","));

  const transfer = await stripeRequest("/transfers", stripeSecretKey, { params });

  const now = new Date().toISOString();
  const { error: updateError } = await serviceClient
    .from("payouts")
    .update({
      status: "released",
      released_at: now,
      withdrawal_requested_at: now,
      stripe_account_id: seller.stripe_account_id,
      stripe_transfer_id: transfer.id,
      stripe_transfer_status: "created",
      failure_reason: null,
    })
    .in("id", payoutIds);

  if (updateError) {
    return jsonResponse({
      error: "Stripe transfer created but payout rows were not updated",
      detail: updateError.message,
      stripe_transfer_id: transfer.id,
    }, 500);
  }

  return jsonResponse({
    status: "released",
    amount_cents: amount,
    currency,
    payout_count: payouts.length,
    stripe_account_id: seller.stripe_account_id,
    stripe_transfer_id: transfer.id,
  });
});
