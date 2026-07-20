import { getAppSettings, type AppSettings } from './settings';
import type { Bindings } from './types';

type DeviceRow = { id: number; push_token: string };
type AccessToken = { token: string; expiresAt: number };
type SendOptions = {
  fetcher?: typeof fetch;
  accessTokenProvider?: (env: Bindings) => Promise<string>;
  now?: Date;
};

const FCM_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';
const TOKEN_ENDPOINT = 'https://oauth2.googleapis.com/token';
let cachedAccessToken: AccessToken | undefined;

export async function sendUnreadDigestIfDue(
  env: Bindings,
  options: SendOptions = {},
) {
  const settings = await getAppSettings(env.DB);
  const now = options.now ?? new Date();
  if (!notificationIsDue(settings, now)) {
    return { attempted: 0, sent: 0, failed: 0, disabled: 0, skipped: 'not due' };
  }

  const since = settings.last_notification_at ?? '1970-01-01 00:00:00';
  const unread = await env.DB.prepare(`SELECT count(*) AS count FROM entries e
    JOIN entry_states s ON s.entry_id = e.id
    WHERE s.read = 0 AND e.created_at > ?`).bind(since).first<{ count: number }>();
  if (!unread?.count) {
    await markNotificationChecked(env.DB);
    return { attempted: 0, sent: 0, failed: 0, disabled: 0, skipped: 'no new unread entries' };
  }
  if (!hasCredentials(env)) {
    return { attempted: 0, sent: 0, failed: 0, disabled: 0, skipped: 'FCM credentials are not configured' };
  }

  const { results: devices } = await env.DB.prepare(
    'SELECT id, push_token FROM devices WHERE enabled = 1 ORDER BY id LIMIT 20',
  ).all<DeviceRow>();
  if (!devices.length) return { attempted: 0, sent: 0, failed: 0, disabled: 0 };

  const accessToken = await (options.accessTokenProvider ?? getAccessToken)(env);
  const fetcher = options.fetcher ?? fetch;
  const results = await Promise.all(devices.map(async device => {
    const response = await fetcher(
      `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(env.FIREBASE_PROJECT_ID!)}/messages:send`,
      {
        method: 'POST',
        headers: {
          authorization: `Bearer ${accessToken}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token: device.push_token,
            notification: {
              title: 'Readline',
              body: '新しい未読記事があります',
            },
            data: {
              view: 'unread',
            },
            android: { priority: 'high' },
            apns: { payload: { aps: { sound: 'default' } } },
          },
        }),
      },
    );
    if (response.ok) return { sent: true, disabled: false };

    const invalidToken = await isInvalidTokenResponse(response);
    if (invalidToken) {
      await env.DB.prepare(
        'UPDATE devices SET enabled = 0, updated_at = CURRENT_TIMESTAMP WHERE id = ?',
      ).bind(device.id).run();
    }
    return { sent: false, disabled: invalidToken };
  }));

  const summary = {
    attempted: devices.length,
    sent: results.filter(result => result.sent).length,
    failed: results.filter(result => !result.sent).length,
    disabled: results.filter(result => result.disabled).length,
  };
  if (summary.sent > 0) await markNotificationChecked(env.DB);
  return summary;
}

export function notificationIsDue(settings: AppSettings, now: Date) {
  const last = parseSqliteDate(settings.last_notification_at);
  if (!last) return true;
  if (settings.notification_mode === 'interval') {
    return now.getTime() - last.getTime() >= settings.notification_interval_hours * 3_600_000;
  }

  const offset = settings.notification_timezone_offset_minutes * 60_000;
  const localNow = new Date(now.getTime() + offset);
  const localLast = new Date(last.getTime() + offset);
  const today = localNow.toISOString().slice(0, 10);
  const lastDay = localLast.toISOString().slice(0, 10);
  const minutes = localNow.getUTCHours() * 60 + localNow.getUTCMinutes();
  return lastDay < today && minutes >= settings.notification_time_minutes;
}

function parseSqliteDate(value: string | null) {
  if (!value) return null;
  const parsed = new Date(value.includes('T') ? value : `${value.replace(' ', 'T')}Z`);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}

async function markNotificationChecked(db: D1Database) {
  await db.prepare(`UPDATE app_settings SET last_notification_at = CURRENT_TIMESTAMP,
    updated_at = CURRENT_TIMESTAMP WHERE id = 1`).run();
}

async function getAccessToken(env: Bindings) {
  if (cachedAccessToken && cachedAccessToken.expiresAt > Date.now() + 60_000) {
    return cachedAccessToken.token;
  }
  const now = Math.floor(Date.now() / 1000);
  const assertion = await signJwt(
    { alg: 'RS256', typ: 'JWT' },
    {
      iss: env.FIREBASE_CLIENT_EMAIL!,
      scope: FCM_SCOPE,
      aud: TOKEN_ENDPOINT,
      iat: now,
      exp: now + 3600,
    },
    env.FIREBASE_PRIVATE_KEY!,
  );
  const response = await fetch(TOKEN_ENDPOINT, {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  if (!response.ok) throw new Error(`FCM OAuth failed with HTTP ${response.status}`);
  const value = await response.json<{ access_token: string; expires_in?: number }>();
  cachedAccessToken = {
    token: value.access_token,
    expiresAt: Date.now() + (value.expires_in ?? 3600) * 1000,
  };
  return value.access_token;
}

async function signJwt(
  header: Record<string, unknown>,
  claims: Record<string, unknown>,
  privateKey: string,
) {
  const unsigned = `${base64Url(JSON.stringify(header))}.${base64Url(JSON.stringify(claims))}`;
  const pem = privateKey.replaceAll('\\n', '\n')
    .replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g, '');
  const keyBytes = Uint8Array.from(atob(pem), character => character.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    'pkcs8',
    keyBytes,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(unsigned),
  );
  return `${unsigned}.${base64UrlBytes(new Uint8Array(signature))}`;
}

function base64Url(value: string) {
  return base64UrlBytes(new TextEncoder().encode(value));
}

function base64UrlBytes(value: Uint8Array) {
  let binary = '';
  for (const byte of value) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');
}

async function isInvalidTokenResponse(response: Response) {
  try {
    const body = await response.json<{
      error?: { details?: Array<{ '@type'?: string; errorCode?: string }> };
    }>();
    const fcmError = body.error?.details?.find(
      detail => detail['@type'] === 'type.googleapis.com/google.firebase.fcm.v1.FcmError',
    );
    return fcmError?.errorCode === 'UNREGISTERED' ||
      fcmError?.errorCode === 'INVALID_ARGUMENT';
  } catch {
    return false;
  }
}

function hasCredentials(env: Bindings) {
  return Boolean(
    env.FIREBASE_PROJECT_ID && env.FIREBASE_CLIENT_EMAIL && env.FIREBASE_PRIVATE_KEY,
  );
}
