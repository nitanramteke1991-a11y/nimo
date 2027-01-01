import type { AuthContext } from "./auth";

export interface PaymentEnv {
  RAZORPAY_KEY_ID?: string;
  RAZORPAY_KEY_SECRET?: string;
  RAZORPAY_WEBHOOK_SECRET?: string;
}
export class PaymentError extends Error {
  constructor(message: string, readonly status = 400, readonly code = "PAYMENT_ERROR") { super(message); }
}
const hex = (bytes: ArrayBuffer) => Array.from(new Uint8Array(bytes), b => b.toString(16).padStart(2, "0")).join("");
async function hmac(secret: string, value: string): Promise<string> {
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return hex(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(value)));
}
function customer(identity: AuthContext) {
  if (!identity.roles.includes("customer")) throw new PaymentError("Customer account required", 403, "FORBIDDEN");
}
function planPayload(raw: string): Record<string, unknown> {
  try { const v: unknown = JSON.parse(raw); return v && typeof v === "object" && !Array.isArray(v) ? v as Record<string, unknown> : {}; } catch { return {}; }
}
export async function createRazorpayOrder(db: D1Database, env: PaymentEnv, identity: AuthContext, input: Record<string, unknown>) {
  customer(identity);
  if (!env.RAZORPAY_KEY_ID || !env.RAZORPAY_KEY_SECRET) throw new PaymentError("Payment service is not configured", 503, "PAYMENT_UNAVAILABLE");
  const kind = input.kind;
  let amountPaise = 0, referenceId: string | null = null, metadata: Record<string, unknown> = {};
  if (kind === "wallet_topup") {
    const amount = Number(input.amountRupees);
    if (!Number.isSafeInteger(amount) || amount < 10 || amount > 10000) throw new PaymentError("Wallet top-up must be between ₹10 and ₹10,000", 400, "INVALID_AMOUNT");
    amountPaise = amount * 100;
  } else if (kind === "subscription") {
    const planId = typeof input.planId === "string" ? input.planId : "";
    if (!/^[a-zA-Z0-9_-]{1,120}$/.test(planId)) throw new PaymentError("Valid planId is required");
    const row = await db.prepare("SELECT payload_json FROM legacy_content WHERE collection_name = 'subscriptionPlans' AND document_id = ? LIMIT 1").bind(planId).first<{payload_json:string}>();
    if (!row) throw new PaymentError("Plan unavailable",404,"PLAN_UNAVAILABLE");
    const p = planPayload(row.payload_json);
    if (!(p.isPublished === true || p.published === true || p.status === "published") || p.isVisible === false || p.isActive === false) throw new PaymentError("Plan unavailable",404,"PLAN_UNAVAILABLE");
    const rupees = Number(p.price ?? p.amount);
    if (!Number.isSafeInteger(rupees) || rupees <= 0 || rupees > 100000) throw new PaymentError("Plan price is invalid",400,"PLAN_INVALID");
    amountPaise = rupees * 100; referenceId = planId;
    const days = Number(p.validityDays ?? p.durationDays ?? p.validity);
    if (!Number.isInteger(days) || days < 1 || days > 3650) throw new PaymentError("Plan validity is invalid",400,"PLAN_INVALID");
    metadata = { planId, validityDays: days, title: p.titleMr ?? p.title ?? p.name ?? "Subscription", benefits: Array.isArray(p.benefits) ? p.benefits : [] };
  } else if (kind === "application") {
    const applicationId = typeof input.applicationId === "string" ? input.applicationId : "";
    const app = await db.prepare("SELECT customer_id, payment_status, service_snapshot_json FROM applications WHERE id = ? LIMIT 1").bind(applicationId).first<{customer_id:string;payment_status:string;service_snapshot_json:string}>();
    if (!app || app.customer_id !== identity.uid) throw new PaymentError("Application not found",404,"APPLICATION_NOT_FOUND");
    if (app.payment_status === "paid") throw new PaymentError("Application already paid",409,"ALREADY_PAID");
    let first: Record<string, unknown> | undefined;
    try {
      const parsed: unknown = JSON.parse(app.service_snapshot_json);
      if (Array.isArray(parsed) && parsed[0] && typeof parsed[0] === "object") first = parsed[0] as Record<string, unknown>;
    } catch { /* invalid legacy snapshot is treated as an unconfigured fee */ }
    const serviceId = typeof first?.id === "string" ? first.id : "";
    const service = await db.prepare("SELECT price_paise, discounted_price_paise FROM services WHERE id = ? LIMIT 1").bind(serviceId).first<{price_paise:number|null;discounted_price_paise:number|null}>();
    amountPaise = Number(service?.discounted_price_paise ?? service?.price_paise ?? 0);
    if (!Number.isSafeInteger(amountPaise) || amountPaise <= 0) throw new PaymentError("Application fee is not configured for this service",409,"FEE_NOT_CONFIGURED");
    referenceId = applicationId;
  } else throw new PaymentError("Unsupported payment kind",400,"INVALID_KIND");
  const receipt = crypto.randomUUID();
  const response = await fetch("https://api.razorpay.com/v1/orders", {
    method:"POST", headers:{ "authorization":"Basic "+btoa(env.RAZORPAY_KEY_ID+":"+env.RAZORPAY_KEY_SECRET), "content-type":"application/json" },
    body:JSON.stringify({ amount:amountPaise, currency:"INR", receipt, notes:{ customerId:identity.uid, kind:String(kind), referenceId:referenceId ?? "", metadata:JSON.stringify(metadata) } })
  });
  if (!response.ok) throw new PaymentError("Razorpay order could not be created",502,"GATEWAY_ERROR");
  const order = await response.json() as {id?:string;amount?:number;currency?:string};
  if (!order.id || order.amount !== amountPaise || order.currency !== "INR") throw new PaymentError("Razorpay returned an invalid order",502,"GATEWAY_INVALID_RESPONSE");
  const now = new Date().toISOString();
  await db.prepare(`INSERT INTO payment_orders (id, customer_id, provider, provider_order_id, kind, reference_id, amount_paise, currency, status, metadata_json, created_at, updated_at)
    VALUES (?, ?, 'razorpay', ?, ?, ?, ?, 'INR', 'created', ?, ?, ?)`).bind(crypto.randomUUID(),identity.uid,order.id,kind,referenceId,amountPaise,JSON.stringify(metadata),now,now).run();
  return { orderId:order.id, amount:amountPaise, currency:"INR", keyId:env.RAZORPAY_KEY_ID };
}
export async function handleRazorpayWebhook(db: D1Database, env: PaymentEnv, rawBody: string, signature: string | null) {
  if (!env.RAZORPAY_WEBHOOK_SECRET || !signature) throw new PaymentError("Webhook verification is unavailable",401,"WEBHOOK_UNAUTHORIZED");
  const expected = await hmac(env.RAZORPAY_WEBHOOK_SECRET, rawBody);
  if (expected.length !== signature.length || !crypto.subtle) throw new PaymentError("Invalid webhook signature",401,"WEBHOOK_UNAUTHORIZED");
  let mismatch = 0; for(let i=0;i<expected.length;i++) mismatch |= expected.charCodeAt(i) ^ signature.charCodeAt(i);
  if (mismatch !== 0) throw new PaymentError("Invalid webhook signature",401,"WEBHOOK_UNAUTHORIZED");
  const event = JSON.parse(rawBody) as {event?:string;payload?:{payment?:{entity?:{id?:string;order_id?:string;amount?:number;currency?:string;status?:string}}}};
  if (event.event !== "payment.captured") return { received:true, ignored:true };
  const payment = event.payload?.payment?.entity;
  if (!payment?.id || !payment.order_id || payment.status !== "captured" || !Number.isSafeInteger(payment.amount) || payment.currency !== "INR") throw new PaymentError("Invalid captured payment payload",400,"INVALID_WEBHOOK");
  const order = await db.prepare("SELECT * FROM payment_orders WHERE provider = 'razorpay' AND provider_order_id = ? LIMIT 1").bind(payment.order_id).first<Record<string,unknown>>();
  if (!order || order.amount_paise !== payment.amount || order.currency !== payment.currency) throw new PaymentError("Payment does not match the order",409,"PAYMENT_MISMATCH");
  if (order.status === "captured") return { received:true, duplicate:true };
  const now = new Date().toISOString(), customerId = String(order.customer_id), orderId = String(order.id);
  const paymentId = String(payment.id), kind = String(order.kind), ref = typeof order.reference_id === "string" ? order.reference_id : null;
  const stmts = [
    db.prepare("UPDATE payment_orders SET status='captured', provider_payment_id=?, updated_at=? WHERE id=? AND status='created'").bind(paymentId,now,orderId),
    db.prepare("INSERT INTO payments (id, application_id, user_id, provider, provider_order_id, provider_payment_id, amount_paise, currency, status, verified_at, provider_payload_json, created_at) VALUES (?, ?, ?, 'razorpay', ?, ?, ?, 'INR', 'captured', ?, '{}', ?)").bind(crypto.randomUUID(),kind==="application"?ref:null,customerId,payment.order_id,paymentId,payment.amount,now,now)
  ];
  if (kind === "wallet_topup") {
    stmts.push(db.prepare("INSERT INTO wallet_accounts (customer_id,balance_paise,updated_at) VALUES (?, ?, ?) ON CONFLICT(customer_id) DO UPDATE SET balance_paise=wallet_accounts.balance_paise+excluded.balance_paise,updated_at=excluded.updated_at").bind(customerId,payment.amount,now));
    stmts.push(db.prepare("INSERT INTO wallet_transactions (id,customer_id,kind,amount_paise,provider_payment_id,created_at) VALUES (?,?,'topup',?,?,?)").bind(crypto.randomUUID(),customerId,payment.amount,paymentId,now));
  } else if (kind === "application" && ref) {
    stmts.push(db.prepare("UPDATE applications SET payment_status='paid',updated_at=? WHERE id=? AND customer_id=? AND payment_status!='paid'").bind(now,ref,customerId));
  } else if (kind === "subscription" && ref) {
    const meta = planPayload(String(order.metadata_json ?? "{}")), days = Number(meta.validityDays);
    if (!Number.isInteger(days) || days < 1 || days > 3650) throw new PaymentError("Subscription metadata is invalid",409,"PLAN_INVALID");
    const end = new Date(Date.now()+days*86400000).toISOString(), subId=crypto.randomUUID();
    stmts.push(db.prepare("UPDATE customer_subscriptions SET status='expired',updated_at=? WHERE customer_id=? AND status='active'").bind(now,customerId));
    stmts.push(db.prepare("INSERT INTO customer_subscriptions (id,customer_id,plan_id,plan_snapshot_json,status,payment_status,amount_minor,currency,starts_at,ends_at,created_at,updated_at) VALUES (?,?,?,?, 'active','paid',?,'INR',?,?,?,?)").bind(subId,customerId,ref,JSON.stringify(meta),payment.amount,now,end,now,now));
    stmts.push(db.prepare("INSERT INTO subscription_payment_events (id,customer_id,subscription_id,provider,provider_order_id,provider_payment_id,amount_minor,currency,status,event_id,created_at) VALUES (?,?,?,'razorpay',?,?,?,'INR','captured',?,?)").bind(crypto.randomUUID(),customerId,subId,payment.order_id,paymentId,payment.amount,crypto.randomUUID(),now));
  }
  const results = await db.batch(stmts);
  if ((results[0]?.meta?.changes ?? 0) !== 1) return { received:true, duplicate:true };
  return { received:true, captured:true, kind };
}

export async function getMyWallet(db: D1Database, identity: AuthContext) {
  customer(identity);
  const account = await db.prepare("SELECT balance_paise FROM wallet_accounts WHERE customer_id = ? LIMIT 1").bind(identity.uid).first<{balance_paise:number}>();
  const rows = await db.prepare("SELECT id,kind,amount_paise,reference_id,description,created_at FROM wallet_transactions WHERE customer_id = ? ORDER BY created_at DESC LIMIT 100").bind(identity.uid).all<Record<string,unknown>>();
  return { balancePaise: Number(account?.balance_paise ?? 0), transactions: rows.results ?? [] };
}
export async function payApplicationFromWallet(db: D1Database, identity: AuthContext, applicationId: string) {
  customer(identity);
  if (!/^[a-zA-Z0-9_-]{1,120}$/.test(applicationId)) throw new PaymentError("Valid applicationId is required");
  const app = await db.prepare("SELECT customer_id,payment_status,service_snapshot_json FROM applications WHERE id = ? LIMIT 1").bind(applicationId).first<{customer_id:string;payment_status:string;service_snapshot_json:string}>();
  if (!app || app.customer_id !== identity.uid) throw new PaymentError("Application not found",404,"APPLICATION_NOT_FOUND");
  if (app.payment_status === "paid") throw new PaymentError("Application already paid",409,"ALREADY_PAID");
  let serviceId = "";
  try { const parsed: unknown = JSON.parse(app.service_snapshot_json); if (Array.isArray(parsed) && typeof parsed[0]?.id === "string") serviceId = parsed[0].id; } catch {}
  const service = await db.prepare("SELECT price_paise,discounted_price_paise FROM services WHERE id=? LIMIT 1").bind(serviceId).first<{price_paise:number|null;discounted_price_paise:number|null}>();
  const amount = Number(service?.discounted_price_paise ?? service?.price_paise ?? 0);
  if (!Number.isSafeInteger(amount) || amount <= 0) throw new PaymentError("Application fee is not configured",409,"FEE_NOT_CONFIGURED");
  const txnId = crypto.randomUUID(), now = new Date().toISOString();
  const result = await db.batch([
    db.prepare("INSERT INTO wallet_transactions (id,customer_id,kind,amount_paise,reference_id,description,created_at) SELECT ?,?,'debit',?,?,?,? WHERE EXISTS (SELECT 1 FROM wallet_accounts WHERE customer_id=? AND balance_paise>=?) AND NOT EXISTS (SELECT 1 FROM wallet_transactions WHERE customer_id=? AND reference_id=? AND kind='debit') AND EXISTS (SELECT 1 FROM applications WHERE id=? AND customer_id=? AND payment_status!='paid')").bind(txnId,identity.uid,amount,applicationId,"Application payment",now,identity.uid,amount,identity.uid,applicationId,applicationId,identity.uid),
    db.prepare("UPDATE wallet_accounts SET balance_paise=balance_paise-?,updated_at=? WHERE customer_id=? AND balance_paise>=? AND EXISTS (SELECT 1 FROM wallet_transactions WHERE id=?)").bind(amount,now,identity.uid,amount,txnId),
    db.prepare("UPDATE applications SET payment_status='paid',updated_at=? WHERE id=? AND customer_id=? AND payment_status!='paid' AND EXISTS (SELECT 1 FROM wallet_transactions WHERE id=?)").bind(now,applicationId,identity.uid,txnId),
    db.prepare("INSERT INTO payments (id,application_id,user_id,provider,amount_paise,currency,status,verified_at,provider_payload_json,created_at) SELECT ?,?,?,'wallet',?,'INR','captured',?,'{}',? WHERE EXISTS (SELECT 1 FROM wallet_transactions WHERE id=?)").bind(crypto.randomUUID(),applicationId,identity.uid,amount,now,now,txnId)
  ]);
  if ((result[0]?.meta?.changes ?? 0) !== 1 || (result[1]?.meta?.changes ?? 0) !== 1 || (result[2]?.meta?.changes ?? 0) !== 1) {
    throw new PaymentError("Wallet balance is insufficient or application is already paid",409,"WALLET_PAYMENT_FAILED");
  }
  return { applicationId, amountPaise:amount, status:"paid", paidFrom:"wallet" };
}

export async function getMyPayments(db: D1Database, identity: AuthContext) {
  customer(identity);
  const rows = await db.prepare(
    "SELECT id,application_id,provider,provider_order_id,provider_payment_id,amount_paise,currency,status,verified_at,created_at FROM payments WHERE user_id=? ORDER BY created_at DESC LIMIT 100"
  ).bind(identity.uid).all<Record<string,unknown>>();
  return rows.results ?? [];
}
