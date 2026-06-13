type StripeRequestOptions = {
  method?: "GET" | "POST";
  params?: URLSearchParams;
};

export async function stripeRequest(
  path: string,
  secretKey: string,
  options: StripeRequestOptions = {},
) {
  const method = options.method ?? "POST";
  const res = await fetch(`https://api.stripe.com/v1${path}`, {
    method,
    headers: {
      Authorization: `Bearer ${secretKey}`,
      ...(method === "POST"
        ? { "Content-Type": "application/x-www-form-urlencoded" }
        : {}),
    },
    body: method === "POST" ? options.params : undefined,
  });

  const data = await res.json();
  if (!res.ok) {
    throw new Error(JSON.stringify(data));
  }

  return data;
}

export function appendAccountControllerParams(params: URLSearchParams) {
  params.set("controller[fees][payer]", "application");
  params.set("controller[losses][payments]", "application");
  params.set("controller[stripe_dashboard][type]", "express");
  params.set("capabilities[transfers][requested]", "true");
}
