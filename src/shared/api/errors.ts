import type { ApiErrorCode } from './contracts';

/** Every failed call rejects with this, whatever the transport. */
export class ApiError extends Error {
  readonly code: ApiErrorCode;

  constructor(code: ApiErrorCode, message: string) {
    super(message);
    this.name = 'ApiError';
    this.code = code;
  }
}

export function isApiError(value: unknown): value is ApiError {
  return value instanceof ApiError;
}

export function abortError(): DOMException {
  return new DOMException('The request was aborted', 'AbortError');
}
