// Supabase Edge Function: send-push
// Tetikleyici: Database Webhook (public.notifications -> INSERT) veya doğrudan POST
// Gerekli Secret: FIREBASE_SERVICE_ACCOUNT_JSON (Firebase Console -> Service Accounts -> Generate new private key)

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

interface NotificationRecord {
  id?: string;
  user_id: string;
  type?: string;
  title: string;
  body?: string | null;
  data?: Record<string, unknown>;
}

function base64UrlEncode(data: Uint8Array | string): string {
  const bytes = typeof data === "string" ? new TextEncoder().encode(data) : data;
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const clean = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(clean);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

async function getGoogleAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: now,
      exp: now + 3600,
    }),
  );
  const signingInput = `${header}.${claim}`;

  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    cryptoKey,
    new TextEncoder().encode(signingInput),
  );
  const jwt = `${signingInput}.${base64UrlEncode(new Uint8Array(signature))}`;

  const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });
  if (!tokenRes.ok) {
    const errText = await tokenRes.text();
    throw new Error(`Google OAuth token failed: ${tokenRes.status} ${errText}`);
  }
  const tokenJson = await tokenRes.json();
  return tokenJson.access_token as string;
}

function formatTitleAndBody(rec: NotificationRecord): { title: string; body: string } {
  const prefixMap: Record<string, string> = {
    announcement: "📣 Yönetim Duyurusu",
    admin_broadcast: "📣 Yönetim Duyurusu",
    admin_reply: "💬 Talep Yanıtı",
    admin_report: "🚨 Yeni Şikayet",
    ticket: "🛠️ Talep Güncellemesi",
    staff_ticket: "🛠️ Talep Güncellemesi",
    swap: "🔄 Becayiş",
    laundry: "🧺 Çamaşırhane",
    meal: "🍽️ Yemek Menüsü",
    message: "💬 Yeni Mesaj",
    post: "📌 Topluluk İlanı",
    forum: "💬 Forum",
    trust: "🛡️ Güven Skoru",
    competition: "🏆 Yarışma Odası",
    reminder: "⏰ Hatırlatıcı",
  };
  const prefix = prefixMap[rec.type ?? ""] ?? "🔔 cepteYURT";
  const title = `${prefix} • ${rec.title}`;
  const trimmedBody = (rec.body ?? "").trim();
  const body = trimmedBody.length > 0
    ? trimmedBody
    : "Detayları görmek için cepteYURT’u aç.";
  return { title, body };
}

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  try {
    const saRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON");
    if (!saRaw) {
      return Response.json(
        { ok: false, error: "FIREBASE_SERVICE_ACCOUNT_JSON secret is not set" },
        { status: 500 },
      );
    }
    const sa = JSON.parse(saRaw) as ServiceAccount;

    const payload = await req.json();
    const record: NotificationRecord | undefined = payload?.record ?? payload;
    if (!record?.user_id || !record?.title) {
      return Response.json(
        { ok: false, error: "Missing record.user_id or record.title" },
        { status: 400 },
      );
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    const { data: tokens, error: tokenErr } = await supabase
      .from("user_fcm_tokens")
      .select("token")
      .eq("user_id", record.user_id);

    if (tokenErr) throw tokenErr;
    if (!tokens || tokens.length === 0) {
      return Response.json({ ok: true, sent: 0, reason: "no_tokens" });
    }

    const accessToken = await getGoogleAccessToken(sa);
    const { title, body } = formatTitleAndBody(record);
    const fcmEndpoint = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;

    const staleTokens: string[] = [];
    let sent = 0;

    for (const row of tokens) {
      const fcmToken = row.token as string;
      const res = await fetch(fcmEndpoint, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token: fcmToken,
            notification: { title, body },
            android: {
              priority: "HIGH",
              notification: {
                channel_id: "cepteyurt_alerts",
                icon: "ic_stat_cepteyurt",
                color: "#1F6E75",
                sound: "default",
              },
            },
            data: {
              notification_id: String(record.id ?? ""),
              type: String(record.type ?? "general"),
            },
          },
        }),
      });

      if (res.ok) {
        sent++;
      } else {
        const errBody = await res.text();
        if (
          res.status === 404 ||
          errBody.includes("UNREGISTERED") ||
          errBody.includes("Requested entity was not found")
        ) {
          staleTokens.push(fcmToken);
        }
      }
    }

    if (staleTokens.length > 0) {
      await supabase
        .from("user_fcm_tokens")
        .delete()
        .in("token", staleTokens);
    }

    return Response.json({
      ok: true,
      sent,
      total: tokens.length,
      cleaned: staleTokens.length,
    });
  } catch (err) {
    return Response.json(
      { ok: false, error: err instanceof Error ? err.message : String(err) },
      { status: 500 },
    );
  }
});
