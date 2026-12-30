import type { AuthContext } from "./auth";

export interface ApplicationRow {
  id: string;
  application_number: number | null;
  customer_id: string;
  manager_operator_id: string | null;
  status: string;
  payment_status: string;
  created_at: string | null;
  updated_at: string | null;
}

export class ApplicationAccessError extends Error {
  constructor() {
    super("Application access denied");
    this.name = "ApplicationAccessError";
  }
}

export async function listApplications(
  _db: D1Database,
  _identity: AuthContext
): Promise<ApplicationRow[]> {
  throw new ApplicationAccessError();
}

export async function getApplication(
  _db: D1Database,
  _identity: AuthContext,
  _applicationId: string
): Promise<ApplicationRow | null> {
  return null;
}
