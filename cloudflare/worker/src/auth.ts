import type { Env } from "./index";

export interface AuthContext {
  uid: string;
  roles: string[];
}

export class AuthServiceUnavailableError extends Error {}

export async function authenticate(
  _request: Request,
  _env: Env
): Promise<AuthContext | null> {
  return null;
}
