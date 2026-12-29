/// Older requests are refused, so that nobody can send a copy of one later.
/// RevenueCat signs every retry anew.
export const toleranceMs = 5 * 60 * 1000;

/// Whether RevenueCat signed exactly these bytes, a moment ago.
///
/// The header looks like `t=<unix seconds>,v1=<hex>`. The second part is an
/// HMAC-SHA256 of `<unix seconds>.<body>`.
export async function isSigned(
  body: Uint8Array,
  header: string | null,
  secret: string,
  nowMs: number,
): Promise<boolean> {
  const parts = /^t=(\d{1,12}),v1=([0-9a-f]{64})$/.exec(header ?? "");
  if (parts === null) return false;
  const [, time, signature] = parts;
  if (Math.abs(nowMs - Number(time) * 1000) > toleranceMs) return false;

  const start = new TextEncoder().encode(`${time}.`);
  const signed = new Uint8Array(start.length + body.length);
  signed.set(start);
  signed.set(body, start.length);
  // Compares in constant time.
  return crypto.subtle.verify(
    "HMAC",
    await importKey(secret, "verify"),
    Uint8Array.from(signature.match(/../g)!, (byte) => parseInt(byte, 16)),
    signed,
  );
}

export function importKey(
  secret: string,
  use: "sign" | "verify",
): Promise<CryptoKey> {
  return crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    [use],
  );
}
