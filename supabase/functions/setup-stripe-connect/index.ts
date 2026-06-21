import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";
import { appendAccountControllerParams, stripeRequest } from "../_shared/stripe.ts";

type ProfileRow = {
  id: string;
  display_name: string;
  seller_program: string;
  settlement_strategy: string;
  stripe_account_id: string | null;
  stripe_charges_enabled: boolean;
  stripe_payouts_enabled: boolean;
};

async function handleRequest(req: Request): Promise<Response> {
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
  const siteUrl = Deno.env.get("SITE_URL") ?? "https://web-six-black-33.vercel.app";
  const connectCountry = Deno.env.get("STRIPE_CONNECT_COUNTRY") ?? "HK";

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
    .select(`
      id,
      display_name,
      seller_program,
      settlement_strategy,
      stripe_account_id,
      stripe_charges_enabled,
      stripe_payouts_enabled
    `)
    .eq("id", userData.user.id)
    .single();

  if (profileError || !profile) {
    return jsonResponse({ error: "Seller profile not found" }, 404);
  }

  const seller = profile as ProfileRow;
  if (seller.seller_program === "directory") {
    return jsonResponse({
      error: "Directory seller does not use Stripe Connect",
      code: "directory_seller",
    }, 409);
  }

  let accountId = seller.stripe_account_id;
  let chargesEnabled = seller.stripe_charges_enabled;
  let payoutsEnabled = seller.stripe_payouts_enabled;

  if (!accountId) {
    // Reaching this branch already means the platform approved the profile as
    // invite_connect or self_serve_connect. Stripe account creation happens
    // only when that approved seller explicitly starts hosted onboarding.
    const params = new URLSearchParams();
    params.set("country", connectCountry);
    if (userData.user.email) {
      params.set("email", userData.user.email);
    }
    params.set("business_profile[name]", seller.display_name);
    params.set("metadata[seller_id]", seller.id);
    appendAccountControllerParams(params);

    const account = await stripeRequest("/accounts", stripeSecretKey, { params });
    accountId = account.id as string;
    chargesEnabled = Boolean(account.charges_enabled);
    payoutsEnabled = Boolean(account.payouts_enabled);

    const { error } = await serviceClient
      .from("profiles")
      .update({
        stripe_account_id: accountId,
        stripe_onboarding_status: payoutsEnabled ? "complete" : "pending",
        stripe_charges_enabled: chargesEnabled,
        stripe_payouts_enabled: payoutsEnabled,
      })
      .eq("id", seller.id);

    if (error) {
      return jsonResponse({ error: "Failed to save Stripe account", detail: error.message }, 500);
    }
  } else {
    const account = await stripeRequest(`/accounts/${accountId}`, stripeSecretKey, { method: "GET" });
    chargesEnabled = Boolean(account.charges_enabled);
    payoutsEnabled = Boolean(account.payouts_enabled);
    await serviceClient
      .from("profiles")
      .update({
        stripe_onboarding_status: payoutsEnabled ? "complete" : "pending",
        stripe_charges_enabled: chargesEnabled,
        stripe_payouts_enabled: payoutsEnabled,
      })
      .eq("id", seller.id);
  }

  if (payoutsEnabled) {
    return jsonResponse({
      status: "complete",
      stripe_account_id: accountId,
      charges_enabled: chargesEnabled,
      payouts_enabled: payoutsEnabled,
    });
  }

  const linkParams = new URLSearchParams();
  linkParams.set("account", accountId);
  linkParams.set("refresh_url", `${siteUrl}/#/payouts?stripe_connect=refresh`);
  linkParams.set("return_url", `${siteUrl}/#/payouts?stripe_connect=return`);
  linkParams.set("type", "account_onboarding");

  const accountLink = await stripeRequest("/account_links", stripeSecretKey, {
    params: linkParams,
  });

  return jsonResponse({
    status: "requires_onboarding",
    stripe_account_id: accountId,
    url: accountLink.url,
    charges_enabled: chargesEnabled,
    payouts_enabled: payoutsEnabled,
    seller_program: seller.seller_program,
    settlement_strategy: seller.settlement_strategy,
  });
}

Deno.serve(async (req) => {
  try {
    return await handleRequest(req);
  } catch (error) {
    const detail = error instanceof Error ? error.message : String(error);
    console.error("setup-stripe-connect failed", detail);
    return jsonResponse({
      error: "Stripe Connect setup failed",
      detail,
    }, 500);
  }
});
