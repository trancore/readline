import { describe, expect, it } from 'vitest';
import { parseId, verifyBearerToken } from '../src/http';

describe('HTTP helpers', () => {
  it('accepts positive integer identifiers', () => {
    expect(parseId('42')).toBe(42);
  });

  it.each(['', '0', '-1', '1.5', 'not-a-number'])('rejects invalid id %j', raw => {
    expect(() => parseId(raw)).toThrow('Invalid id');
  });

  it('verifies bearer credentials without direct secret comparison', async () => {
    await expect(verifyBearerToken('Bearer expected-token', 'expected-token')).resolves.toBe(true);
    await expect(verifyBearerToken('Bearer wrong-token', 'expected-token')).resolves.toBe(false);
    await expect(verifyBearerToken(undefined, 'expected-token')).resolves.toBe(false);
    await expect(verifyBearerToken('expected-token', 'expected-token')).resolves.toBe(false);
  });
});
