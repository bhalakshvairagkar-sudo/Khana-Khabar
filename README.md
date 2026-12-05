# Khana Khabar (खाना खबर)

An AI-powered street-food vendor companion & customer discovery Flutter app built with the **"Street Poster"** Material 3 visual identity, Supabase realtime backend, and Gemini AI.

## Key Features

- **Bolke Hisaab (FREE Voice-First Bookkeeping)**
  - Microphone speech-to-text in Hindi (`hi_IN`), English (`en_IN`), and Marathi (`mr_IN`).
  - Gemini structured extraction + strict schema validation (`KhataSchemaValidator`) that flags missing/ambiguous fields instead of guessing.
  - Editable review cards, preserved original transcripts, explicit confirmation before saving, and a 14-day filterable confirmed ledger.
- **AI Business Advisor (Raju Bhaiya Easy Guide)**
  - Strictly scoped to the authenticated vendor's own records (`sales`, `expenses`, `menu_items`, `ratings`).
  - Deterministic metrics computed in Dart first (`AdvisorMetricsEngine`), then explained by Gemini in simple Hindi/Hinglish/English with an illustrative **Raju Bhaiya** story example.
  - Separates **Measured Facts**, **Easy Action Steps**, **Illustrative Raju Example**, and **Data Freshness**.
- **Tomorrow's Demand Predictor**
  - Transparent weighted-weekday statistical baseline (`weighted-weekday-baseline-v1`) using confirmed historical sales only and excluding missing days rather than treating them as zero.
  - Shows confidence levels (`LOW DATA`, `MEDIUM`, `HIGH`), low-data warnings, `modelVersion`, labelled 21-day demo sample history toggle, and a plain-language Gemini prep summary.
- **Preserved Core Capabilities**
  - Vendor Dashboard (Live Profit Pulse, Cost-per-Plate & Dish Profit calculator), 1-tap Menu availability (`Available` / `Almost Sold Out` / `Sold Out`), 360° interactive Vendor Card Studio, Vendor Inbox with Gemini draft replies, Customer Discovery (open stalls first, optional GPS distance sorting), Today's vs Overall ratings, and grounded Customer Menu Assistant.
  - 1-click **Instant Demo Preview (Sample Data)** mode on the login screen for offline/live walkthroughs without modifying real cloud data.

## Running Locally

```powershell
flutter pub get
flutter run --dart-define=GEMINI_API_KEY=YOUR_KEY
```

You can also connect a Gemini API key (`AQ....` or `AIza...`) or server proxy URL (`GEMINI_PROXY_URL`) inside the app under **Settings → AI Connection**.

## Verification

```powershell
flutter analyze
flutter test
```
