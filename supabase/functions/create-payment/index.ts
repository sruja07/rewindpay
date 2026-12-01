import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, jsonError, jsonSuccess } from "../_shared/response.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonError("UNAUTHORIZED", "Missing authorization header", 401);
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      { global: { headers: { Authorization: authHeader } } },
    );

    const { data: { user }, error: authError } = await supabase.auth.getUser();
    if (authError || !user) {
      return jsonError("UNAUTHORIZED", "Invalid or expired session", 401);
    }

    const body = await req.json();
    const recipientName = String(body.recipient_name ?? "").trim();
    const recipientVpa = String(body.recipient_vpa ?? "").trim();
    const amount = Number(body.amount ?? 0);
    const paymentNote = String(body.payment_note ?? "").trim();
    const paymentSource = body.payment_source === "qr" ? "qr" : "manual";
    const riskScore = Number(body.risk_score ?? 0);
    const riskLevel = String(body.risk_level ?? "LOW");
    const safetyDecision = String(body.safety_decision ?? "ALLOW");
    const requestedStatus = String(body.status ?? "simulated_success");

    if (!recipientName || !recipientVpa || !Number.isFinite(amount) || amount <= 0) {
      return jsonError("INVALID_REQUEST", "Invalid payment payload", 400);
    }

    const allowedStatuses = new Set([
      "simulated_success",
      "cancelled",
      "safety_hold",
    ]);
    if (!allowedStatuses.has(requestedStatus)) {
      return jsonError("INVALID_STATUS", "Unsupported transaction status", 400);
    }

    if (safetyDecision === "SAFETY_HOLD" && requestedStatus === "simulated_success") {
      return jsonError(
        "SAFETY_HOLD_REQUIRED",
        "Critical-risk payments cannot be marked successful without resolving Safety Hold",
        403,
      );
    }

    const { data: tx, error: insertError } = await supabase
      .from("transactions")
      .insert({
        user_id: user.id,
        recipient_name: recipientName,
        recipient_vpa: recipientVpa,
        amount,
        currency: "INR",
        payment_note: paymentNote,
        payment_source: paymentSource,
        status: requestedStatus,
        risk_score: riskScore,
        risk_level: riskLevel,
        safety_decision: safetyDecision,
      })
      .select()
      .single();

    if (insertError) {
      return jsonError("DB_ERROR", "Failed to record transaction", 500);
    }

    return jsonSuccess({ transaction: tx }, 201);
  } catch {
    return jsonError("INTERNAL_ERROR", "Unable to create payment", 500);
  }
});
