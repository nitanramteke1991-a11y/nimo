import type { AuthContext } from "./auth";

export class DocumentAccessError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(message: string, status = 403, code = "DOCUMENT_ACCESS_DENIED") {
    super(message);
    this.name = "DocumentAccessError";
    this.status = status;
    this.code = code;
  }
}

export interface UploadFile {
  name: string;
  type: string;
  size: number;
  arrayBuffer(): Promise<ArrayBuffer>;
}

interface ApplicationRow {
  id: string;
  customer_id: string;
  manager_operator_id: string | null;
  status: string;
  payment_status: string;
}

interface DocumentRow {
  id: string;
  application_id: string;
  uploaded_by: string;
  document_kind: string;
  original_name: string | null;
  content_type: string | null;
  file_size_bytes: number | null;
  is_deleted: number;
  r2_object_key: string;
  created_at: string;
}

export interface DocumentMetadata {
  id: string;
  applicationId: string;
  uploadedBy: string;
  kind: string;
  originalName: string | null;
  contentType: string | null;
  sizeBytes: number | null;
  createdAt: string;
}

const MAX_FILE_SIZE = 15 * 1024 * 1024;
const ALLOWED_TYPES: Record<string, string> = {
  "application/pdf": ".pdf",
  "image/jpeg": ".jpg",
  "image/png": ".png"
};

function isAdmin(identity: AuthContext): boolean {
  return identity.roles.includes("admin") || identity.roles.includes("super_admin");
}

function isCustomerWithoutAdminAccess(identity: AuthContext): boolean {
  return identity.roles.includes("customer") && !isAdmin(identity);
}

function canReadApplication(identity: AuthContext, application: ApplicationRow): boolean {
  if (isAdmin(identity)) return true;
  if (identity.roles.includes("customer") && application.customer_id === identity.uid) return true;
  return identity.roles.includes("manager_operator")
    && application.manager_operator_id === identity.uid;
}

async function loadApplication(
  db: D1Database,
  applicationId: string
): Promise<ApplicationRow> {
  const application = await db
    .prepare(
      `SELECT id, customer_id, manager_operator_id, status, payment_status
       FROM applications WHERE id = ? LIMIT 1`
    )
    .bind(applicationId)
    .first<ApplicationRow>();
  if (!application) throw new DocumentAccessError("Application not found", 404, "NOT_FOUND");
  return application;
}

function safeFileName(name: string): string {
  const leaf = name.split(/[\\/]/).pop() ?? "document";
  const cleaned = leaf.normalize("NFKC").replace(/[^a-zA-Z0-9._-]+/g, "_").replace(/^\.+/, "").slice(0, 100);
  return cleaned || "document";
}

function validateUpload(file: UploadFile): { contentType: string; extension: string; originalName: string } {
  if (!file || typeof file.arrayBuffer !== "function") {
    throw new DocumentAccessError("A file is required", 400, "FILE_REQUIRED");
  }
  if (!Number.isSafeInteger(file.size) || file.size <= 0 || file.size > MAX_FILE_SIZE) {
    throw new DocumentAccessError("File must be between 1 byte and 15 MB", 413, "FILE_SIZE_INVALID");
  }
  const contentType = file.type.toLowerCase().split(";")[0].trim();
  const extension = ALLOWED_TYPES[contentType];
  if (!extension) {
    throw new DocumentAccessError("Only PDF, JPG and PNG files are allowed", 415, "FILE_TYPE_UNSUPPORTED");
  }
  return { contentType, extension, originalName: safeFileName(file.name) };
}

function mayUpload(identity: AuthContext, application: ApplicationRow, kind: string): boolean {
  if (isAdmin(identity)) return ["customer_upload", "manager_attachment", "admin_attachment", "generated_output"].includes(kind);
  if (identity.roles.includes("customer")) {
    return application.customer_id === identity.uid
      && ["pending", "correction_required"].includes(application.status)
      && kind === "customer_upload";
  }
  if (identity.roles.includes("manager_operator")) {
    return application.manager_operator_id === identity.uid
      && ["assigned", "in_progress"].includes(application.status)
      && ["manager_attachment", "generated_output"].includes(kind);
  }
  return false;
}

function metadata(row: DocumentRow): DocumentMetadata {
  return {
    id: row.id,
    applicationId: row.application_id,
    uploadedBy: row.uploaded_by,
    kind: row.document_kind,
    originalName: row.original_name,
    contentType: row.content_type,
    sizeBytes: row.file_size_bytes,
    createdAt: row.created_at
  };
}

export async function createApplicationDocument(
  db: D1Database,
  bucket: R2Bucket,
  identity: AuthContext,
  applicationId: string,
  file: UploadFile,
  kind = "customer_upload"
): Promise<DocumentMetadata> {
  const application = await loadApplication(db, applicationId);
  if (!mayUpload(identity, application, kind)) {
    throw new DocumentAccessError("You cannot upload this document for the application");
  }
  const fileInfo = validateUpload(file);
  const body = await file.arrayBuffer();
  if (body.byteLength !== file.size || body.byteLength > MAX_FILE_SIZE) {
    throw new DocumentAccessError("Uploaded file size does not match the declared size", 400, "FILE_SIZE_MISMATCH");
  }

  const bytes = new Uint8Array(body);
  const signatureMatches =
    (fileInfo.contentType === "application/pdf" && new TextDecoder().decode(bytes.slice(0, 5)) === "%PDF-")
    || (fileInfo.contentType === "image/png" && bytes.length >= 8
      && bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47
      && bytes[4] === 0x0d && bytes[5] === 0x0a && bytes[6] === 0x1a && bytes[7] === 0x0a)
    || (fileInfo.contentType === "image/jpeg" && bytes.length >= 3
      && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff);
  if (!signatureMatches) {
    throw new DocumentAccessError("File content does not match its declared type", 415, "FILE_CONTENT_INVALID");
  }

  const id = crypto.randomUUID();
  const objectKey = `applications/${applicationId}/${id}${fileInfo.extension}`;
  const now = new Date().toISOString();
  const auditId = crypto.randomUUID();

  await bucket.put(objectKey, body, {
    httpMetadata: { contentType: fileInfo.contentType, cacheControl: "private, no-store" },
    customMetadata: { documentId: id, applicationId, uploadedBy: identity.uid }
  });

  try {
    await db.batch([
      db.prepare(
        `INSERT INTO application_documents
         (id, application_id, uploaded_by, document_kind, original_name, content_type,
          r2_object_key, file_size_bytes, is_deleted, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0, ?)`
      ).bind(
        id, applicationId, identity.uid, kind, fileInfo.originalName,
        fileInfo.contentType, objectKey, body.byteLength, now
      ),
      db.prepare(
        `INSERT INTO audit_events
         (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
         VALUES (?, ?, 'application.document_uploaded', 'application', ?, ?, ?)`
      ).bind(
        auditId, identity.uid, applicationId,
        JSON.stringify({ documentId: id, kind, sizeBytes: body.byteLength }), now
      )
    ]);
  } catch {
    await bucket.delete(objectKey);
    throw new Error("Document metadata could not be saved");
  }

  return {
    id,
    applicationId,
    uploadedBy: identity.uid,
    kind,
    originalName: fileInfo.originalName,
    contentType: fileInfo.contentType,
    sizeBytes: body.byteLength,
    createdAt: now
  };
}

export async function listApplicationDocuments(
  db: D1Database,
  _bucket: R2Bucket,
  identity: AuthContext,
  applicationId: string
): Promise<DocumentMetadata[]> {
  const application = await loadApplication(db, applicationId);
  if (!canReadApplication(identity, application)) {
    throw new DocumentAccessError("You cannot access this application's documents");
  }
  const rows = await db.prepare(
    `SELECT id, application_id, uploaded_by, document_kind, original_name,
            content_type, file_size_bytes, is_deleted, r2_object_key, created_at
     FROM application_documents
     WHERE application_id = ? AND is_deleted = 0
     ORDER BY created_at ASC`
  ).bind(applicationId).all<DocumentRow>();

  return (rows.results ?? [])
    .filter((row) => {
      if (!isCustomerWithoutAdminAccess(identity)) return true;
      if (row.document_kind === "customer_upload") return true;
      return row.document_kind === "generated_output" && application.payment_status === "paid";
    })
    .map(metadata);
}

export async function getApplicationDocument(
  db: D1Database,
  bucket: R2Bucket,
  identity: AuthContext,
  applicationId: string,
  documentId: string
): Promise<{ metadata: DocumentMetadata; object: R2ObjectBody }> {
  const application = await loadApplication(db, applicationId);
  if (!canReadApplication(identity, application)) {
    throw new DocumentAccessError("You cannot access this application's documents");
  }

  const row = await db.prepare(
    `SELECT d.id, d.application_id, d.uploaded_by, d.document_kind, d.original_name,
            d.content_type, d.file_size_bytes, d.is_deleted, d.r2_object_key, d.created_at
     FROM application_documents d
     WHERE d.id = ? AND d.application_id = ? AND d.is_deleted = 0
     LIMIT 1`
  ).bind(documentId, applicationId).first<DocumentRow>();

  if (!row) throw new DocumentAccessError("Document not found", 404, "NOT_FOUND");
  if (isCustomerWithoutAdminAccess(identity)) {
    if (row.document_kind === "generated_output" && application.payment_status !== "paid") {
      throw new DocumentAccessError("Payment must be verified before downloading this document", 402, "PAYMENT_REQUIRED");
    }
    if (row.document_kind !== "customer_upload" && row.document_kind !== "generated_output") {
      throw new DocumentAccessError("Customers cannot access internal application attachments", 403, "DOCUMENT_ACCESS_DENIED");
    }
  }
  const object = await bucket.get(row.r2_object_key);
  if (!object) throw new DocumentAccessError("Document file not found", 404, "FILE_NOT_FOUND");
  return { metadata: metadata(row), object };
}
