# REWINDPAY 💳
### Pause the Pressure. Protect the Payment.

**RewindPay** is an AI-powered payment protection system designed to detect suspicious transactions and prevent digital payment fraud caused by social engineering, impersonation, urgency, and fraudulent recipients.

## 🚀 Key Features

- **AI Recipient Intelligence:** Uses Google Gemini and web research to investigate recipients and organizations.
- **Fraud Risk Assessment:** Evaluates transaction amount, recipient trust, spending patterns, urgency, and other risk indicators.
- **Risk Classification:** Categorizes payments into Low, Medium, High, and Critical risk levels.
- **Trusted Contact Alerts:** Notifies configured trusted contacts about potentially suspicious payment attempts.
- **QR & Merchant Verification:** Checks merchant information and identifies suspicious QR payment details.
- **Wallet Management:** Supports simulated wallet balances and transaction history.
- **Safety Holds:** Pauses high-risk payment attempts for additional verification.

## 🛠️ Tech Stack

- Flutter & Dart
- Supabase & PostgreSQL
- Google Gemini API
- Web Research API
- Supabase Edge Functions
- Git & GitHub

## 🗄️ Database

Supabase stores:
- User profiles and wallet balances
- Transactions and recipients
- Risk assessments and safety holds
- Trusted contacts
- QR scans and merchant information
- User behavior statistics and vendor alerts

## ⚙️ How It Works

1. User initiates a payment.
2. RewindPay investigates the recipient.
3. Gemini analyzes available research evidence.
4. The risk engine evaluates transaction parameters.
5. The system allows, warns, pauses, or holds the payment.
6. Relevant information is stored in Supabase.

## 🎯 Project Objective

To make digital payments safer by combining AI-powered intelligence, fraud detection, behavioral analysis, and trusted-contact intervention.

## 📌 Project Status

Currently under development. Backend integration, AI recipient intelligence, and Android deployment are being worked on.

**Note:** RewindPay is a cybersecurity prototype. All payment transactions are simulated; it does not execute real UPI or bank transfers.