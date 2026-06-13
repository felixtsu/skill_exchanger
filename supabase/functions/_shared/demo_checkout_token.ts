type DemoCheckoutPayload = {
  order_id: string;
  exp: number;
};

const encoder = new TextEncoder();

function toBase64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) {
    binary += String.fromCharCode(byte);
  }
  return btoa(binary).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}

function fromBase64Url(value: string): Uint8Array {
  const base64 = value.replaceAll("-", "+").replaceAll("_", "/").padEnd(
    Math.ceil(value.length / 4) * 4,
    "=",
  );
  const binary = atob(base64);
  return Uint8Array.from(binary, (char) => char.charCodeAt(0));
}

async function importKey(secret: string): Promise<CryptoKey> {
  return crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign", "verify"],
  );
}

export async function signDemoCheckoutToken(
  payload: DemoCheckoutPayload,
  secret: string,
): Promise<string> {
  const payloadBytes = encoder.encode(JSON.stringify(payload));
  const body = toBase64Url(payloadBytes);
  const key = await importKey(secret);
  const signature = await crypto.subtle.sign("HMAC", key, encoder.encode(body));
  return `${body}.${toBase64Url(new Uint8Array(signature))}`;
}

export async function verifyDemoCheckoutToken(
  token: string,
  secret: string,
): Promise<DemoCheckoutPayload | null> {
  const [body, signature] = token.split(".");
  if (!body || !signature) return null;

  const key = await importKey(secret);
  const valid = await crypto.subtle.verify(
    "HMAC",
    key,
    fromBase64Url(signature),
    encoder.encode(body),
  );
  if (!valid) return null;

  const payload = JSON.parse(new TextDecoder().decode(fromBase64Url(body))) as DemoCheckoutPayload;
  if (!payload.order_id || payload.exp < Math.floor(Date.now() / 1000)) return null;
  return payload;
}
