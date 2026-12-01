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
    const recipient = String(body.recipient ?? "").trim();
    const amount = Number(body.amount ?? 0);
    const note = String(body.note ?? "").trim();
    const paymentSource = body.payment_source === "qr" ? "qr" : "manual";
    const userReportedScam = Boolean(body.user_reported_scam_context);
    const userReportedRemote = Boolean(body.user_reported_remote_access);

    if (!recipient || !Number.isFinite(amount) || amount <= 0) {
      return jsonError("INVALID_REQUEST", "Invalid recipient or amount", 400);
    }

    const { data: history } = await supabase
      .from("transactions")
      .select("amount, recipient_vpa, recipient_name, status, created_at")
      .eq("user_id", user.id)
      .neq("status", "cancelled")
      .order("created_at", { ascending: false })
      .limit(50);

    const { data: trusted } = await supabase
      .from("recipients")
      .select("recipient_name, vpa, is_trusted, is_verified")
      .eq("user_id", user.id);

    const signals: Array<Record<string, unknown>> = [];
    const unavailable: string[] = [
      "Recipient verification data unavailable.",
      "Remote access detection unavailable on this device.",
    ];
    let score = 0;

    const normalized = recipient.toLowerCase();
    const known = (history ?? []).some(
      (t) =>
        String(t.recipient_vpa).toLowerCase() === normalized ||
        String(t.recipient_name).toLowerCase() === normalized,
    ) || (trusted ?? []).some(
      (r) =>
        String(r.vpa).toLowerCase() === normalized ||
        String(r.recipient_name).toLowerCase() === normalized,
    );

    if (!known) {
      score += 15;
      signals.push({
        code: "NEW_RECIPIENT",
        label: "New recipient",
        severity: "medium",
        score: 15,
        description: "This recipient has no previous transaction history.",
      });
    }

    const isVerified = (trusted ?? []).some(
      (r) =>
        (String(r.vpa).toLowerCase() === normalized ||
          String(r.recipient_name).toLowerCase() === normalized) &&
        r.is_verified === true,
    );
    if (!isVerified) {
      score += 10;
      signals.push({
        code: "RECIPIENT_UNVERIFIED",
        label: "Recipient unverified",
        severity: "low",
        score: 10,
        description: "Recipient verification data unavailable.",
      });
    }

    const validAmounts = (history ?? []).map((t) => Number(t.amount));
    if (validAmounts.length < 2) {
      unavailable.push("INSUFFICIENT_HISTORY");
    } else {
      const avg = validAmounts.reduce((a, b) => a + b, 0) / validAmounts.length;
      if (avg > 0 && amount >= avg * 3 && amount >= 5000) {
        score += 20;
        signals.push({
          code: "HIGH_AMOUNT_DEVIATION",
          label: "Unusual transaction amount",
          severity: "high",
          score: 20,
          description: "The payment exceeds your normal transaction pattern.",
        });
      }
    }

    const lowerNote = note.toLowerCase();
    if (
      userReportedScam ||
      ["urgent", "immediately", "kyc", "verify", "refund"].some((k) =>
        lowerNote.includes(k),
      )
    ) {
      score += 15;
      signals.push({
        code: "URGENCY_DETECTED",
        label: "Urgency detected",
        severity: "high",
        score: 15,
        description: "Urgent payment pressure was reported.",
      });
    }

    if (
      ["arrest", "police", "block", "blocked", "suspend", "freeze"].some((k) =>
        lowerNote.includes(k),
      )
    ) {
      score += 25;
      signals.push({
        code: "THREAT_DETECTED",
        label: "Threat or authority impersonation",
        severity: "critical",
        score: 25,
        description: "Threatening or authority-impersonation language detected.",
      });
    }

    if (userReportedRemote) {
      score += 20;
      signals.push({
        code: "REMOTE_ACCESS_REPORTED",
        label: "Remote access reported",
        severity: "high",
        score: 20,
        description: "User reported active screen-sharing or remote access.",
      });
    }

    const normalizedScore = Math.min(100, Math.max(0, score));
    const riskLevel = normalizedScore >= 85
      ? "CRITICAL"
      : normalizedScore >= 60
      ? "HIGH"
      : normalizedScore >= 30
      ? "MEDIUM"
      : "LOW";
    const decision = riskLevel === "CRITICAL"
      ? "SAFETY_HOLD"
      : riskLevel === "HIGH"
      ? "PAUSE_AND_REVIEW"
      : riskLevel === "MEDIUM"
      ? "WARN_AND_CONFIRM"
      : "ALLOW";

    return jsonSuccess({
      risk_score: normalizedScore,
      risk_level: riskLevel,
      decision,
      payment_source: paymentSource,
      signals,
      unavailable_signals: unavailable,
      recommendations: [
        "Verify the recipient independently",
        "Never pay under urgency or threat",
      ],
    });
  } catch {
    return jsonError("INTERNAL_ERROR", "Unable to analyze payment", 500);
  }
});
