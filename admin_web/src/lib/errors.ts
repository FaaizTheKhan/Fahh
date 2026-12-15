interface SupabaseLikeError {
  message?: string;
  code?: string;
  details?: string;
  hint?: string;
}

function asSupabaseError(error: unknown): SupabaseLikeError {
  if (error && typeof error === 'object') {
    const candidate = error as SupabaseLikeError;
    return candidate;
  }
  if (typeof error === 'string') return { message: error };
  return {};
}

/**
 * Converts Postgres/PostgREST failures into operator-readable text and calls
 * out the common schema-drift cases explicitly.
 */
export function describeDbError(
  error: unknown,
  context = 'Supabase request',
): string {
  const { message, code, details } = asSupabaseError(error);

  switch (code) {
    case '42P01':
      return `${context} failed: a required table is missing (${message ?? 'undefined table'}). Apply the FAHH schema migrations.`;
    case '42703':
      return `${context} failed: a required column is missing (${message ?? 'undefined column'}). Check the admin schema contract in README.md.`;
    case '42501':
      return `${context} failed: permission denied (${message ?? 'RLS/privilege error'}).`;
    case '23505':
      return `${context} failed: a record with that unique value already exists.`;
    case 'PGRST116':
      return `${context} failed: no matching row was found.`;
    default:
      break;
  }

  if (message) {
    return details ? `${context} failed: ${message} (${details})` : `${context} failed: ${message}`;
  }

  return `${context} failed. Check the Supabase logs for details.`;
}

export function errorMessage(error: unknown, fallback = 'Unexpected error'): string {
  if (error instanceof Error && error.message) return error.message;
  const { message } = asSupabaseError(error);
  return message ?? fallback;
}
