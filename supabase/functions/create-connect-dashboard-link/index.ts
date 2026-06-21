import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";
import { stripeRequest } from "../_shared/stripe.ts";

type SellerProfile = {
  id: string;
  seller_program: string;
  stripe_account_id: string | null;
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
  const { data, error } = await serviceClient
    .from("profiles")
    .select("id, seller_program, stripe_account_id")
    .eq("id", userData.user.id)
    .single();
  if (error || !data) {
    return jsonResponse({ error: "Seller profile not found" }, 404);
  }

  const seller = data as SellerProfile;
  if (seller.seller_program === "directory") {
    return jsonResponse({
      error: "Directory sellers do not have a Stripe connected account",
      code: "directory_seller",
    }, 409);
  }
  if (!seller.stripe_account_id) {
    return jsonResponse({
      error: "Complete Stripe onboarding before opening the dashboard",
      code: "connect_onboarding_required",
    }, 409);
  }

  const loginLink = await stripeRequest(
    `/accounts/${seller.stripe_account_id}/login_links`,
    stripeSecretKey,
  );
  if (typeof loginLink.url !== "string") {
    return jsonResponse({ error: "Stripe did not return a login URL" }, 502);
  }

  return jsonResponse({ url: loginLink.url });
}

Deno.serve(async (req) => {
  try {
    return await handleRequest(req);
  } catch (error) {
    const detail = error instanceof Error ? error.message : String(error);
    console.error("create-connect-dashboard-link failed", detail);
    return jsonResponse({
      error: "Unable to create Stripe Express Dashboard login link",
      detail,
    }, 500);
  }
});
