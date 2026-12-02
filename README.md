<div align="center">

# 💳 RewindPay

### Pause the Pressure. Protect the Payment.

**A pre-authorization safety layer that scores every digital payment from 0–100 and places risky ones on a Safety Hold *before* the money moves.**

![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL-3ECF8E?logo=supabase&logoColor=white)
![Edge Functions](https://img.shields.io/badge/Edge%20Functions-Deno%20%2F%20TS-000000?logo=deno&logoColor=white)
![Gemini](https://img.shields.io/badge/Gemini-Advisory%20AI-8E75B2?logo=googlegemini&logoColor=white)
![Security](https://img.shields.io/badge/Security-RLS%20Enforced-critical)
![Status](https://img.shields.io/badge/Status-Final%20Prototype-blue)

*Built by **Team Karnatabala** · Next Gen Build-a-thon 2026 · Fintech · Team ID `26NGB20153`*

</div>

---

## 📖 Table of Contents

1. [The Problem](#-the-problem)
2. [The Innovation](#-the-innovation)
3. [Key Features](#-key-features)
4. [System Architecture](#-system-architecture)
5. [Risk Analysis Engine](#-risk-analysis-engine)
6. [Protocols & Security Model](#-protocols--security-model)
7. [Tech Stack](#-tech-stack)
8. [Database Design](#-database-design)
9. [Demo Scenario](#-demo-scenario)
10. [Design Decisions](#-design-decisions)
11. [Project Status](#-project-status)
12. [Limitations & Future Scope](#-limitations--future-scope)
13. [Getting Started](#-getting-started)

---

## 🎯 The Problem

In social-engineering scams (fake police verification, impersonation, "act now" threats), victims **authorize UPI payments themselves**. They usually realise the fraud only after the money is hard to recover.

Existing systems are good at *detecting* risk but offer **no practical final window to stop the payment**.

## 💡 The Innovation

> **Most fraud systems detect risk. RewindPay adds the missing intervention window.**

RewindPay sits between *"user taps Pay"* and *"money leaves the wallet"*:

- **Pre-authorization, not post-mortem** — the payment is scored and, if necessary, held *before* execution.
- **Deterministic and explainable** — a rule-based weighted engine decides the outcome and shows the user *why* a payment was flagged, not a generic alert.
- **AI as advisor, never the judge** — Gemini adds context, but rules make the final decision, so behaviour stays predictable and auditable.
- **Human in the loop** — critical payments trigger a trusted-contact alert so someone outside the pressure bubble can step in.
- **Low friction** — only risky payments are paused; low-risk payments stay fast.

---

## 🚀 Key Features

| Feature | Description |
|---|---|
| **Explainable Risk Score (0–100)** | Every payment is scored across multiple weighted signals, with a "Why flagged" breakdown. |
| **4-Tier Risk Classification** | Low, Medium, High, Critical, each mapped to a specific action policy. |
| **Safety Hold** | Payments scoring 85+ are automatically held, not executed. |
| **Registered-Recipient Verification** | Recipient lookup via secure RPC; identities are masked to protect privacy. |
| **QR Scan & Sticker-Swap Detection** | Live QR scanning with payload signature and merchant-identity checks. |
| **Pressure & Urgency Detection** | Scans payment notes/messages for urgency and threat keywords. |
| **Remote-Access Indicator Checks** | Flags signals associated with screen-sharing / remote-control scams. |
| **Trusted-Contact Alerts** | Notifies a configured contact on critical attempts *(simulated in prototype)*. |
| **Wallet & History** | Balance validation and saved transaction + assessment history. |
| **Row Level Security** | Per-user data isolation enforced at the database layer. |

---

## 🏗️ System Architecture

````mermaid
flowchart TD
    U([👤 User]) --> A

    subgraph CLIENT["📱 Flutter App (Dart)"]
        A[Scan QR / Enter Recipient<br/>Amount · Note]
        L[Live Safety Checklist<br/>+ Score Explanation]
    end

    A -- "HTTPS · JWT" --> B

    subgraph BACKEND["☁️ Supabase Backend"]
        B[Supabase Auth<br/>JWT Sessions]
        C["SECURITY DEFINER RPC<br/>Registered-recipient lookup<br/>(identity masked)"]
        D["⚡ Edge Functions · Deno / TS<br/>Orchestration Layer"]
        E["🧮 Deterministic Risk Engine<br/>Rule-based weighted scoring (0–100)"]
        G["🤖 Gemini API<br/>Advisory only"]
        P{{"Policy Engine"}}
        DB[("🐘 PostgreSQL<br/>+ Row Level Security")]
    end

    B --> C
    C --> D
    D --> E
    D -. "context (non-binding)" .-> G
    G -. "advisory insight" .-> E
    E --> P
    DB <--> D

    P -- "0–29 LOW" --> R1[✅ Allow after confirmation]
    P -- "30–59 MEDIUM" --> R2[⚠️ Warn + require review]
    P -- "60–84 HIGH" --> R3[⏸️ Pause & review]
    P -- "85–100 CRITICAL" --> R4[🛑 Auto Safety Hold<br/>+ Trusted-contact alert]

    R1 & R2 & R3 & R4 --> L
    R4 -. "simulated" .-> TC([📲 Trusted Contact])
````

### Step-by-Step Operation

| # | Stage | What happens |
|---|---|---|
| 1 | **Input** | User scans a RewindPay QR or enters a recipient, amount and note. |
| 2 | **Recipient check** | An RPC verifies the registered recipient and returns a **masked** identity. |
| 3 | **Wallet check** | Rejects ₹0 amounts and insufficient balances. |
| 4 | **Risk scoring** | The rule engine scores all signals into a **0–100** risk value. |
| 5 | **Policy decision** | Outcome is **allow**, **warn**, **pause**, or **auto Safety Hold**. |
| 6 | **Explainability** | A live checklist and a plain-language score explanation are shown. |
| 7 | **Persistence** | Transaction and assessment are saved under RLS. |

---

## 🧮 Risk Analysis Engine

The core of RewindPay is a **deterministic, rule-based weighted scoring engine**. The same inputs always produce the same score, which makes decisions explainable, testable and auditable.

### 🔍 Risk Parameters Evaluated

| # | Parameter | What it checks | Signal output |
|---|---|---|---|
| 1 | **Recipient familiarity** | Is the recipient registered, known, or previously paid? | Passed / Warning |
| 2 | **Amount vs. spending pattern** | Deviation of this amount from the user's normal spending behaviour. | Passed / Warning |
| 3 | **Velocity** | Number and frequency of recent payment attempts. | Passed / Warning |
| 4 | **Timing** | Unusual hours or abrupt behavioural change. | Passed / Warning |
| 5 | **Pressure / urgency keywords** | Scam language and threats in the payment note or message. | Passed / Warning |
| 6 | **QR fraud signals** | QR payload signature validity, merchant identity, sticker-swap indicators. | Passed / Warning |
| 7 | **Remote-access indicators** | Signs of remote-control or screen-share assisted payments. | Passed / Warning |
| 8 | **Wallet balance** | Zero amounts and insufficient balance. | Hard validation |

### 🎚️ Risk Tiers & Action Policy

| Tier | Score | System action |
|:---:|:---:|---|
| 🟢 **LOW** | `0 – 29` | Allow after user confirmation |
| 🟡 **MEDIUM** | `30 – 59` | Warn and require review |
| 🟠 **HIGH** | `60 – 84` | **Pause & review** |
| 🔴 **CRITICAL** | `85 – 100` | **Auto Safety Hold + trusted-contact alert** |

### 🤖 Role of AI

Gemini is used strictly as an **advisory layer**. It can enrich context, but it **never overrides** the rule engine. Reasons:

- **Predictability** — financial decisions should not hinge on non-deterministic output.
- **Auditability** — every score traces back to explicit rules.
- **Resilience** — the safety logic keeps working even if the AI service is unavailable.

---

## 🔐 Protocols & Security Model

| Layer | Mechanism | Purpose |
|---|---|---|
| **Transport** | HTTPS / TLS | Encrypted client ↔ backend communication. |
| **Authentication** | Supabase Auth (email/password, password reset, sessions) with JWT | Verified, session-bound identity. |
| **API protocol** | REST (PostgREST) + RPC calls | Structured access to data and secure functions. |
| **Authorization** | **Row Level Security (RLS)** on every user-owned table | Users can only ever read/write their own rows. |
| **Privileged lookups** | **`SECURITY DEFINER` RPCs** | Recipient verification without exposing other users' data. |
| **Privacy** | Identity masking | Recipients are shown in masked form only. |
| **QR integrity** | Signature + merchant-identity verification | Detects QR sticker-swap tampering. |
| **Serverless compute** | Supabase Edge Functions (Deno / TypeScript) | Server-side orchestration of the risk pipeline. |
| **Config & secrets** | `flutter_dotenv` | Keeps environment config out of source code. |

---

## 🛠️ Tech Stack

### 📱 Frontend: Mobile Client
| Technology | Role |
|---|---|
| **Flutter** | Cross-platform UI framework |
| **Dart** | Application language |
| **mobile_scanner** | Live QR code scanning |
| **qr_flutter** | RewindPay QR generation |
| **flutter_dotenv** | Environment configuration |

### ☁️ Backend: Supabase
| Technology | Role |
|---|---|
| **Supabase Auth** | Email/password auth, reset flow, sessions |
| **PostgreSQL** | Primary relational database |
| **Row Level Security** | Per-user data isolation |
| **`SECURITY DEFINER` RPCs** | Safe, masked recipient lookup |
| **Edge Functions (Deno / TypeScript)** | Serverless risk-pipeline orchestration |

### 🧠 Intelligence
| Technology | Role |
|---|---|
| **Deterministic Risk Engine** | Rule-based weighted 0–100 scoring (decision-maker) |
| **Google Gemini API** | Advisory context only (never the decider) |

### 🧰 Tooling
| Technology | Role |
|---|---|
| **Git & GitHub** | Version control and collaboration |

---

## 🗄️ Database Design

All tables are protected by **Row Level Security**.

| Domain | Stores |
|---|---|
| **Profiles & Wallets** | User profiles, wallet balances |
| **Transactions** | Payment attempts and outcomes |
| **Recipients** | Registered-recipient data (masked on lookup) |
| **Risk Assessments** | Scores, tier, per-parameter results, explanation |
| **Safety Holds** | Held payments awaiting review |
| **Trusted Contacts** | Configured alert contacts |
| **QR Scans & Merchants** | QR payloads, signatures, merchant information |
| **Behaviour Stats & Vendor Alerts** | Spending patterns used for deviation checks |

---

## 🎬 Demo Scenario

**Fake police-verification payment**

1. User scans a QR and enters **₹25,000** with a pressure-laden note.
2. Recipient check → registered user, identity masked.
3. Live checklist runs:
   - Recipient familiarity → ⚠️ Warning
   - Amount vs. spending → ⚠️ Warning
   - Velocity & timing → ✅ Passed
   - Pressure keywords → ⚠️ Warning
   - QR fraud signals → ✅ Passed
4. **Risk score: 92 / 100 → CRITICAL**
5. 🛑 **Payment held, not executed**, and the trusted contact is alerted *(simulated)*.

---

## 🧭 Design Decisions

| Challenge | Decision |
|---|---|
| **Privacy** | Recipient lookup via `SECURITY DEFINER` RPC, with identities masked. |
| **Data isolation** | RLS on every user-owned table. |
| **AI trust** | Gemini is advisory only; **rules decide**. |
| **QR sticker swaps** | Signature + merchant-identity checks. |
| **No live UPI access** | Simulated wallet, transfers and alerts. |

---

## ✅ Project Status

**Final prototype, working end-to-end:** `sign-in → recipient check → QR scan → risk analysis → Safety Hold`

| Module | Status |
|---|---|
| Auth & profiles | ✅ Done |
| Recipient & QR verification | ✅ Done |
| Risk engine (0–100, 4 tiers) | ✅ Done |
| Wallet & history | ✅ Done |
| Safety Hold & RLS | ✅ Done |

---

## ⚠️ Limitations & Future Scope

> **Note:** RewindPay is a cybersecurity prototype. All payments, wallet transfers and trusted-contact alerts are **simulated**. It does **not** execute real UPI or bank transfers. Scores and demo values are illustrative.

**Current limitations**
- Payments and trusted alerts are simulated.
- Rules need tuning against real-world data.
- The AI layer is advisory only.

**Roadmap**
- [ ] Real SMS / push trusted-contact alerts
- [ ] Bank & UPI provider SDK integration
- [ ] Cancel window + evidence report
- [ ] Multi-language & voice warnings
- [ ] Device & network risk signals
- [ ] Scam-pattern dashboards
- [ ] Production-ready **RewindPay SDK/API** for banks and wallets, called as a pre-authorization layer before final approval of high-risk transactions

---

## 🚦 Getting Started

````bash
# 1. Clone the repository
git clone https://github.com/<your-username>/rewindpay.git
cd rewindpay

# 2. Install dependencies
flutter pub get

# 3. Configure environment
cp .env.example .env
# add SUPABASE_URL, SUPABASE_ANON_KEY (and any other required keys)

# 4. Run the app
flutter run
````

> Edge Functions and database migrations live in the Supabase project; deploy them with the Supabase CLI before first run.

---

## 🌍 Who Benefits

Students & first-time users · Senior citizens & families · Small businesses & merchants · Banks, wallets & payment apps · Cybercrime-response & support teams

*Problem context: RBI, "Exploring safeguards in digital payments to curb frauds," 2026.*

---

<div align="center">

**RewindPay gives every high-risk payment one final chance to be stopped before it becomes irreversible.**

Built with ❤️ by **Team Karnatabala** · Next Gen Build-a-thon · Checkpoint 3

</div>
````
````

Hit the copy button on the block, then paste it straight into your `README.md` on GitHub. Swap `<your-username>` in the clone URL before you commit.
