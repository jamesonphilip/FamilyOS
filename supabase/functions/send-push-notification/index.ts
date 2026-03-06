/**
 * Supabase Edge Function: send-push-notification
 *
 * Invoked by database triggers or server-side logic when a medication
 * reminder or task due-date notification should be sent to all registered
 * devices for a household's members.
 *
 * Expected request body:
 * {
 *   "userIds": ["uuid", ...],
 *   "title": "string",
 *   "body": "string",
 *   "data": { ...optional custom payload }
 * }
 *
 * Environment variables required:
 *   APNS_KEY_ID       – APNs auth key ID (10-char string)
 *   APNS_TEAM_ID      – Apple Developer Team ID
 *   APNS_BUNDLE_ID    – App bundle ID (e.g. com.yourco.familyos)
 *   APNS_PRIVATE_KEY  – Contents of the .p8 file (with newlines as \n)
 *   SUPABASE_URL      – Injected automatically by Supabase
 *   SUPABASE_SERVICE_ROLE_KEY – Service-role key for DB access
 */

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

interface PushPayload {
  userIds: string[];
  title: string;
  body: string;
  data?: Record<string, unknown>;
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response("Method not allowed", { status: 405 });
  }

  const authHeader = req.headers.get("Authorization");
  if (authHeader !== `Bearer ${Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")}`) {
    return new Response("Unauthorized", { status: 401 });
  }

  let payload: PushPayload;
  try {
    payload = await req.json();
  } catch {
    return new Response("Invalid JSON", { status: 400 });
  }

  const { userIds, title, body, data = {} } = payload;
  if (!userIds?.length || !title || !body) {
    return new Response("Missing required fields", { status: 400 });
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  // Fetch tokens for all target users
  const { data: tokenRows, error } = await supabase
    .from("push_tokens")
    .select("token, platform")
    .in("user_id", userIds);

  if (error) {
    console.error("Failed to fetch push tokens:", error);
    return new Response("DB error", { status: 500 });
  }

  const results = await Promise.allSettled(
    (tokenRows ?? []).map((row) =>
      row.platform === "apns"
        ? sendApns(row.token, title, body, data)
        : Promise.reject(new Error("Unsupported platform")),
    ),
  );

  const failed = results.filter((r) => r.status === "rejected").length;
  return new Response(
    JSON.stringify({ sent: results.length - failed, failed }),
    { headers: { "Content-Type": "application/json" } },
  );
});

// ---------------------------------------------------------------------------
// APNs delivery via JWT auth (no per-request TLS cert needed)
// ---------------------------------------------------------------------------

async function sendApns(
  deviceToken: string,
  title: string,
  body: string,
  data: Record<string, unknown>,
): Promise<void> {
  const keyId = Deno.env.get("APNS_KEY_ID")!;
  const teamId = Deno.env.get("APNS_TEAM_ID")!;
  const bundleId = Deno.env.get("APNS_BUNDLE_ID")!;
  const privateKeyPem = Deno.env.get("APNS_PRIVATE_KEY")!;

  const jwt = await makeApnsJwt(keyId, teamId, privateKeyPem);

  const apnsHost = "api.push.apple.com"; // use api.sandbox.push.apple.com for dev
  const url = `https://${apnsHost}/3/device/${deviceToken}`;

  const apnsPayload = {
    aps: {
      alert: { title, body },
      sound: "default",
      "content-available": 1,
    },
    ...data,
  };

  const response = await fetch(url, {
    method: "POST",
    headers: {
      authorization: `bearer ${jwt}`,
      "apns-topic": bundleId,
      "apns-push-type": "alert",
      "apns-priority": "10",
      "content-type": "application/json",
    },
    body: JSON.stringify(apnsPayload),
  });

  if (!response.ok) {
    const reason = await response.text();
    throw new Error(`APNs error ${response.status}: ${reason}`);
  }
}

async function makeApnsJwt(
  keyId: string,
  teamId: string,
  pemKey: string,
): Promise<string> {
  const header = base64url(JSON.stringify({ alg: "ES256", kid: keyId }));
  const now = Math.floor(Date.now() / 1000);
  const claims = base64url(JSON.stringify({ iss: teamId, iat: now }));
  const unsigned = `${header}.${claims}`;

  const cryptoKey = await importEcKey(pemKey);
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    cryptoKey,
    new TextEncoder().encode(unsigned),
  );

  return `${unsigned}.${base64url(signature)}`;
}

function base64url(input: string | ArrayBuffer): string {
  const bytes =
    typeof input === "string" ? new TextEncoder().encode(input) : new Uint8Array(input);
  return btoa(String.fromCharCode(...bytes))
    .replace(/\+/g, "-")
    .replace(/\//g, "_")
    .replace(/=+$/, "");
}

async function importEcKey(pem: string): Promise<CryptoKey> {
  const b64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s/g, "");
  const der = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
  return crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
}
