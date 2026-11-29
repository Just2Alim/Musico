const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "apikey, x-client-info, content-type, authorization",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
};

function base64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
}

function encodeJson(value: Record<string, unknown>): string {
  return base64Url(new TextEncoder().encode(JSON.stringify(value)));
}

function pemBytes(pem: string): Uint8Array {
  const body = pem.replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g, "");
  return Uint8Array.from(atob(body), (character) => character.charCodeAt(0));
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: {
        ...corsHeaders,
        "Access-Control-Allow-Origin": request.headers.get("origin") ?? "*",
        "Access-Control-Max-Age": "86400",
      },
    });
  }
  if (request.method !== "GET") {
    return Response.json({ error: "Method not allowed" }, { status: 405, headers: corsHeaders });
  }

  const teamId = Deno.env.get("APPLE_TEAM_ID");
  const keyId = Deno.env.get("APPLE_KEY_ID");
  const privateKey = Deno.env.get("APPLE_PRIVATE_KEY");
  if (!teamId || !keyId || !privateKey) {
    return Response.json({ error: "Apple Music token service is not configured" }, { status: 503, headers: corsHeaders });
  }

  const origin = request.headers.get("origin");
  const allowedOrigins = (Deno.env.get("APPLE_ALLOWED_ORIGINS") ?? "")
    .split(",").map((value) => value.trim()).filter(Boolean);
  if (origin && allowedOrigins.length && !allowedOrigins.includes(origin)) {
    return Response.json({ error: "Origin not allowed" }, { status: 403, headers: corsHeaders });
  }

  try {
    const now = Math.floor(Date.now() / 1000);
    const header = encodeJson({ alg: "ES256", kid: keyId, typ: "JWT" });
    const claims: Record<string, unknown> = { iss: teamId, iat: now, exp: now + 3600 };
    if (origin) claims.origin = [origin];
    const payload = encodeJson(claims);
    const unsigned = `${header}.${payload}`;
    const key = await crypto.subtle.importKey(
      "pkcs8", pemBytes(privateKey), { name: "ECDSA", namedCurve: "P-256" }, false, ["sign"],
    );
    const signature = new Uint8Array(await crypto.subtle.sign(
      { name: "ECDSA", hash: "SHA-256" }, key, new TextEncoder().encode(unsigned),
    ));
    return Response.json({ token: `${unsigned}.${base64Url(signature)}` }, {
      headers: { ...corsHeaders, "Cache-Control": "no-store" },
    });
  } catch {
    return Response.json({ error: "Could not sign Apple Music token" }, { status: 500, headers: corsHeaders });
  }
});
