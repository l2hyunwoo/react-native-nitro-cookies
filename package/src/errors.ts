import { CookieErrorCode } from './types';
import type { CookieError } from './types';

interface OperationContext {
  url?: string;
  /** Supplies `cookieName`. Read only after a failure; callers can pass a missing value. */
  named?: { name: string };
  fallbackCode?: CookieErrorCode;
}

function normalizeCookieError(
  cause: unknown,
  { url, named, fallbackCode }: OperationContext
): CookieError {
  const original =
    cause !== null && (typeof cause === 'object' || typeof cause === 'function')
      ? (cause as { message?: unknown; code?: unknown; stack?: unknown })
      : undefined;
  let message: string;
  try {
    message =
      typeof original?.message === 'string' ? original.message : String(cause);
  } catch {
    message = 'Cookie operation failed';
  }
  const nativeMessage = message.replace(/^NitroCookies\.\w+\(\.\.\.\): /, '');
  // Nitro preserves NSError descriptions and Java exception prefixes as text.
  const nativeCode =
    /^(?:java\.lang\.\w+: )?([A-Z_]+):(?:\s|$)/.exec(nativeMessage)?.[1] ??
    /^Error Domain=([A-Z_]+) Code=-?\d+(?:\s|$)/.exec(nativeMessage)?.[1];
  const error = new Error(message) as CookieError;
  error.code =
    typeof original?.code === 'string' && original.code.length > 0
      ? original.code
      : (Object.values(CookieErrorCode).find((code) => code === nativeCode) ??
        fallbackCode ??
        CookieErrorCode.STORAGE_ERROR);
  error.cause = cause;
  if (typeof original?.stack === 'string') error.stack = original.stack;
  if (url !== undefined) error.url = url;
  const cookieName = named?.name;
  if (cookieName !== undefined) error.cookieName = cookieName;
  return error;
}

export function callSync<T>(context: OperationContext, operation: () => T): T {
  try {
    return operation();
  } catch (error) {
    throw normalizeCookieError(error, context);
  }
}

/** Also turns a synchronous native throw into a rejection. */
export async function callAsync<T>(
  context: OperationContext,
  operation: () => Promise<T>
): Promise<T> {
  try {
    return await operation();
  } catch (error) {
    throw normalizeCookieError(error, context);
  }
}
