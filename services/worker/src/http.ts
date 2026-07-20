import type { Context } from 'hono';
import { z } from 'zod';
import type { Bindings } from './types';

export type AppEnv = { Bindings: Bindings };

export const ok = (data: unknown) => ({ data, error: null });

export const fail = (code: string, message: string) => ({
  data: null,
  error: { code, message },
});

export function parseId(raw: string) {
  const value = Number(raw);
  if (!Number.isInteger(value) || value < 1) throw new Error('Invalid id');
  return value;
}

export async function parseBody<T>(c: Context<AppEnv>, schema: z.ZodType<T>) {
  return schema.parse(await c.req.json());
}

export async function verifyBearerToken(
  authorization: string | undefined,
  expectedToken: string | undefined,
) {
  const provided = authorization?.startsWith('Bearer ')
    ? authorization.slice('Bearer '.length)
    : '';
  if (!provided || !expectedToken) return false;

  const encoder = new TextEncoder();
  const [providedHash, expectedHash] = await Promise.all([
    crypto.subtle.digest('SHA-256', encoder.encode(provided)),
    crypto.subtle.digest('SHA-256', encoder.encode(expectedToken)),
  ]);
  const providedBytes = new Uint8Array(providedHash);
  const expectedBytes = new Uint8Array(expectedHash);
  let difference = 0;
  for (let index = 0; index < providedBytes.length; index += 1) {
    difference |= providedBytes[index] ^ expectedBytes[index];
  }
  return difference === 0;
}
