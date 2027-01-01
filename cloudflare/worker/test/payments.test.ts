import { describe, expect, it } from "vitest";
import { createRazorpayOrder, handleRazorpayWebhook, PaymentError } from "../src/payments";

describe("unified Razorpay payments",()=>{
 it("rejects non-customer checkout",async()=>{
  await expect(createRazorpayOrder({} as never,{}, {uid:"admin",roles:["admin"]},{kind:"wallet_topup",amountRupees:100})).rejects.toBeInstanceOf(PaymentError);
 });
 it("rejects invalid wallet amounts before contacting Razorpay",async()=>{
  await expect(createRazorpayOrder({} as never,{RAZORPAY_KEY_ID:"k",RAZORPAY_KEY_SECRET:"s"},{uid:"c1",roles:["customer"]},{kind:"wallet_topup",amountRupees:1})).rejects.toMatchObject({code:"INVALID_AMOUNT"});
 });
 it("rejects webhook without signature",async()=>{
  await expect(handleRazorpayWebhook({} as never,{RAZORPAY_WEBHOOK_SECRET:"secret"},"{}",null)).rejects.toMatchObject({code:"WEBHOOK_UNAUTHORIZED"});
 });
});
