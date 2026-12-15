import 'server-only';

import { createAdminClient } from '@/lib/supabase/admin';

/**
 * Private Storage buckets used by the FAHH apps (see migration 001).
 */
export const KYC_BUCKET = 'fahh-kyc-docs';
export const PARCEL_PHOTO_BUCKET = 'fahh-parcel-photos';

const DEFAULT_TTL_SECONDS = 60 * 60; // 1 hour

export function isAbsoluteUrl(value: string): boolean {
  return /^https?:\/\//i.test(value);
}

/**
 * Accepts either a raw storage object path (`<uid>/cnic.jpg`), a path prefixed
 * with the bucket name, a leading slash, or an already-signed absolute URL.
 */
export function normalizeStoragePath(
  bucket: string,
  raw: string | null | undefined,
): string | null {
  if (!raw) return null;
  const trimmed = raw.trim();
  if (!trimmed) return null;
  if (isAbsoluteUrl(trimmed)) return trimmed;

  let path = trimmed.replace(/^\/+/, '');
  if (path.startsWith(`${bucket}/`)) {
    path = path.slice(bucket.length + 1);
  }
  return path || null;
}

export function documentKind(path: string | null | undefined): 'image' | 'pdf' | 'unknown' {
  if (!path) return 'unknown';
  const clean = path.split('?')[0].toLowerCase();
  if (/\.(png|jpe?g|webp|gif|avif)$/.test(clean)) return 'image';
  if (clean.endsWith('.pdf')) return 'pdf';
  return 'unknown';
}

/**
 * Mints short-lived signed URLs for private bucket objects.
 * Returns a map keyed by the *original* value so callers can look up by DB value.
 */
export async function signStoragePaths(
  bucket: string,
  rawPaths: Array<string | null | undefined>,
  expiresIn: number = DEFAULT_TTL_SECONDS,
): Promise<Map<string, string | null>> {
  const result = new Map<string, string | null>();

  const raws = Array.from(
    new Set(rawPaths.filter((p): p is string => Boolean(p && p.trim()))),
  );

  if (raws.length === 0) return result;

  const pathByRaw = new Map<string, string>();
  for (const raw of raws) {
    const normalized = normalizeStoragePath(bucket, raw);
    if (!normalized) {
      result.set(raw, null);
      continue;
    }
    if (isAbsoluteUrl(normalized)) {
      result.set(raw, normalized);
      continue;
    }
    pathByRaw.set(raw, normalized);
  }

  const uniquePaths = Array.from(new Set(pathByRaw.values()));
  if (uniquePaths.length === 0) return result;

  const admin = createAdminClient();
  const urlByPath = new Map<string, string>();

  const { data, error } = await admin.storage
    .from(bucket)
    .createSignedUrls(uniquePaths, expiresIn);

  if (!error && data) {
    for (const item of data) {
      if (item.path && item.signedUrl) {
        urlByPath.set(item.path, item.signedUrl);
      }
    }
  }

  // Batch signing fails if any single object is missing. Fall back to
  // per-object signing so one broken document never hides the rest.
  const missing = uniquePaths.filter((path) => !urlByPath.has(path));
  if (missing.length > 0) {
    const settled = await Promise.allSettled(
      missing.map(async (path) => {
        const { data: single } = await admin.storage
          .from(bucket)
          .createSignedUrl(path, expiresIn);
        return { path, url: single?.signedUrl ?? null };
      }),
    );

    for (const entry of settled) {
      if (entry.status === 'fulfilled' && entry.value.url) {
        urlByPath.set(entry.value.path, entry.value.url);
      }
    }
  }

  for (const [raw, path] of pathByRaw.entries()) {
    result.set(raw, urlByPath.get(path) ?? null);
  }

  return result;
}
