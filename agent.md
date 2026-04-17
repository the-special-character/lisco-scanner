# Agent.md — Business Card Scanner → Frappe CRM

## Project Overview

A cross-platform mobile application built with Flutter that scans business cards (front + back), extracts contact information using Google ML Kit, and saves the data as a **Lead** or **Contact** in Frappe CRM via REST API.

---

## Skills & Tooling

| Purpose | Skill / Tool |
|---|---|
| Flutter development patterns | https://skills.sh/flutter/skills |
| UI generation (components + screens) | https://skills.sh/google-labs-code/stitch-skills/stitch-loop |
| Design consistency | https://skills.sh/google-labs-code/stitch-skills/design-md |
| OCR / Card scanning | Google ML Kit (Text Recognition v2) |
| CRM backend | Frappe CRM REST API |

> **UI Rule:** Always generate UI using `design.md` (Stitch) for consistent design tokens, spacing, typography, and component patterns. Never hand-code UI from scratch without first referencing the active `design.md`.

---

## Tech Stack

- **Framework:** Flutter (latest stable) — iOS + Android
- **Language:** Dart
- **OCR:** `google_mlkit_text_recognition` (v2, Latin + multilingual script support)
- **Camera:** `camera` package
- **HTTP:** `dio`
- **State Management:** Riverpod
- **Local Storage:** `flutter_secure_storage` (for API token/session)
- **Image Processing:** `image` package (crop, rotate, enhance before OCR)
- **UI Generation:** Stitch (`design.md` → component code)
- **No test-driven development** — no test files, no `test/` directory setup

---

## Project Structure

```
lib/
├── main.dart
├── app/
│   ├── app.dart                  # MaterialApp + router
│   └── router.dart               # GoRouter routes
├── core/
│   ├── constants/
│   │   ├── api_constants.dart    # Frappe base URL, endpoints
│   │   └── app_constants.dart
│   ├── theme/                    # Design tokens from design.md
│   │   ├── app_theme.dart
│   │   ├── app_colors.dart
│   │   └── app_typography.dart
│   └── utils/
│       ├── card_parser.dart      # OCR text → structured fields
│       └── image_utils.dart      # Pre-processing helpers
├── features/
│   ├── scan/
│   │   ├── presentation/
│   │   │   ├── scan_screen.dart
│   │   │   └── scan_review_screen.dart
│   │   ├── providers/
│   │   │   └── scan_provider.dart
│   │   └── widgets/
│   │       ├── camera_overlay_widget.dart
│   │       └── scan_guide_widget.dart
│   ├── card_review/
│   │   ├── presentation/
│   │   │   └── card_review_screen.dart
│   │   ├── providers/
│   │   │   └── card_review_provider.dart
│   │   └── widgets/
│   │       ├── extracted_field_tile.dart
│   │       └── card_image_preview.dart
│   ├── crm/
│   │   ├── data/
│   │   │   ├── frappe_api_service.dart
│   │   │   └── frappe_api_service.g.dart
│   │   ├── models/
│   │   │   ├── frappe_lead.dart
│   │   │   ├── frappe_contact.dart
│   │   │   └── extracted_card_data.dart
│   │   └── providers/
│   │       └── crm_provider.dart
│   └── settings/
│       ├── presentation/
│       │   └── settings_screen.dart
│       └── providers/
│           └── settings_provider.dart
└── shared/
    └── widgets/
        ├── primary_button.dart
        ├── field_editor_tile.dart
        └── save_type_selector.dart
```

---

## Core Feature Flow

```
App Launch
    └── Settings check (Frappe URL + API Key configured?)
            ├── No → Settings Screen
            └── Yes → Home Screen
                        └── [Scan Card Button]
                                └── Camera Screen (front side)
                                        └── Capture Front
                                                └── Prompt: "Scan back side?" (Yes / Skip)
                                                        └── Capture Back (optional)
                                                                └── OCR Processing
                                                                        └── Review & Edit Screen
                                                                                └── Select: Lead or Contact
                                                                                        └── Duplicate Check (GET query)
                                                                                                ├── Duplicate found → Warning Sheet
                                                                                                │   ├── View Existing
                                                                                                │   ├── Update Existing (PUT)
                                                                                                │   └── Save Anyway (force POST)
                                                                                                └── No duplicate → POST to Frappe CRM
                                                                                                        └── Success / Error feedback
```

---

## Scanning & OCR — Target: ≥ 90% Accuracy

### Camera Capture Strategy
- Use `camera` package with **high resolution preset** (`ResolutionPreset.high`)
- Display a card-shaped overlay guide (85×54mm aspect ratio) to help user align
- Auto-capture when image sharpness score crosses threshold (Laplacian variance)
- Allow manual capture fallback via shutter button
- Capture **both front and back** — combine extracted text before parsing

### Image Pre-Processing Pipeline (before ML Kit)
```dart
// Sequence applied in image_utils.dart
1. Auto-rotate based on EXIF orientation
2. Crop to card bounding box (guided by overlay)
3. Resize to 1600px max width (balance between speed and OCR quality)
4. Contrast enhancement (adaptive histogram equalization)
5. Convert to grayscale if background is noisy
```

### ML Kit Configuration
```yaml
google_mlkit_text_recognition: ^0.13.0
```
- Use **`TextRecognitionScript.latin`** as primary; add `chinese` / `devanagari` as needed
- Run OCR on **both front and back images independently**, then merge `RecognizedText` blocks
- Process all `TextBlock → TextLine → TextElement` hierarchy for maximum field coverage

### Field Extraction — `card_parser.dart`

Use regex + heuristic rules to extract the following fields:

| Field | Detection Strategy |
|---|---|
| Full Name | First prominent line (large font block), Title-case heuristic, not matching email/phone/URL |
| Job Title / Designation | Line below name OR keyword match (Manager, Director, CEO, etc.) |
| Company / Organization | Logo-adjacent block OR "Inc", "Ltd", "Pvt", "Corp", "LLP" suffix match |
| Email | Regex: `[\w.+-]+@[\w-]+\.[a-z]{2,}` |
| Phone (Mobile) | Regex: `\+?[\d\s\-().]{7,15}`, labeled "Mobile" / "M" / "Cell" |
| Phone (Work) | Same regex, labeled "Tel" / "T" / "Office" / "Ph" |
| Website | Regex: `(https?://)?[www.]?[\w-]+\.[a-z]{2,}(/\S*)?` |
| LinkedIn | URL containing `linkedin.com` |
| Address | Multi-line block containing city/state/PIN/ZIP patterns |
| City | Parse from address block |
| State | Parse from address block |
| Country | Parse from address block or phone country code |
| Postal Code | Regex: `\b\d{6}\b` (India) or `\b\d{5}(-\d{4})?\b` (US) |

**Confidence scoring:**
- Each extracted field gets a `0.0–1.0` confidence score
- Fields with score `< 0.6` are flagged for user review (highlighted in orange on Review Screen)
- Overall card confidence = average of all field scores — show to user as accuracy indicator

---

## Review & Edit Screen

- Display captured card image(s) at top (tappable to zoom)
- List all extracted fields as **editable tiles** (`ExtractedFieldTile`)
  - Show field label, extracted value, edit icon
  - Low-confidence fields shown with warning color (from `design.md` token)
- User can **add missing fields** manually
- **Save As selector** — segmented control or bottom sheet:
  - `Lead` (default)
  - `Contact`
- Primary CTA: **"Save to Frappe CRM"**

---

## Frappe CRM API Integration

### Authentication
- Use **API Key + API Secret** (Token auth) — hardcoded as default credentials, pre-loaded into `flutter_secure_storage` on first app launch
- Header: `Authorization: token <api_key>:<api_secret>`

### Pre-Configured Connection (Default / Production)

> These values are the live production credentials. Pre-load them on app first launch via `AppConfig.seedDefaultCredentials()`. User can still override in Settings if needed.

| Config | Value |
|---|---|
| Base URL | `https://crm.liscosystems.com` |
| API Key | `69f98b55b621769` |
| API Secret | `3f6f8f62bdcda76` |

**`lib/core/constants/api_constants.dart`**
```dart
class ApiConstants {
  // Frappe CRM — Lisco Systems (Production)
  static const String baseUrl      = 'https://crm.liscosystems.com';
  static const String defaultApiKey    = '69f98b55b621769';
  static const String defaultApiSecret = '3f6f8f62bdcda76';

  // Endpoints
  static const String leadEndpoint    = '/api/resource/CRM Lead';
  static const String contactEndpoint = '/api/resource/Contact';
  static const String uploadEndpoint  = '/api/method/upload_file';

  // Auth header helper
  static String get authHeader =>
      'token $defaultApiKey:$defaultApiSecret';
}
```

**First-launch seeding — `lib/core/utils/app_config.dart`**
```dart
Future<void> seedDefaultCredentials(FlutterSecureStorage storage) async {
  final existing = await storage.read(key: 'frappe_base_url');
  if (existing == null) {
    await storage.write(key: 'frappe_base_url',    value: ApiConstants.baseUrl);
    await storage.write(key: 'frappe_api_key',     value: ApiConstants.defaultApiKey);
    await storage.write(key: 'frappe_api_secret',  value: ApiConstants.defaultApiSecret);
  }
}
```

Call `seedDefaultCredentials()` inside `main()` before `runApp()`.

### Lead Endpoint

```
POST /api/resource/CRM Lead
Content-Type: application/json
Authorization: token <key>:<secret>
```

**Mapped Payload:**
```json
{
  "lead_name": "<full_name>",
  "job_title": "<designation>",
  "organization": "<company>",
  "email": "<email>",
  "mobile_no": "<mobile_phone>",
  "phone": "<work_phone>",
  "website": "<website>",
  "city": "<city>",
  "state": "<state>",
  "country": "<country>",
  "lead_owner": "<logged_in_user_email>",
  "source": "Business Card",
  "no_of_employees": null,
  "custom_linkedin": "<linkedin_url>",
  "custom_card_front_image": "<base64_or_attachment>",
  "custom_card_back_image": "<base64_or_attachment>"
}
```

### Contact Endpoint

```
POST /api/resource/Contact
Content-Type: application/json
Authorization: token <key>:<secret>
```

**Mapped Payload:**
```json
{
  "first_name": "<first_name>",
  "last_name": "<last_name>",
  "designation": "<designation>",
  "company_name": "<company>",
  "email_ids": [{ "email_id": "<email>", "is_primary": 1 }],
  "phone_nos": [
    { "phone": "<mobile_phone>", "is_primary_mobile_no": 1 },
    { "phone": "<work_phone>", "is_primary_phone": 1 }
  ],
  "website": "<website>",
  "city": "<city>",
  "state": "<state>",
  "country": "<country>",
  "custom_linkedin": "<linkedin_url>",
  "custom_card_front_image": "<base64_or_attachment>",
  "custom_card_back_image": "<base64_or_attachment>"
}
```

> **Custom Fields Note:** `custom_linkedin`, `custom_card_front_image`, `custom_card_back_image` must be added as Custom Fields in Frappe CRM. Document this for deployment.

### Duplicate Detection — Check Before Create

Before posting a new Lead or Contact, **always run a duplicate check** against Frappe CRM. Never blindly POST — query first.

#### Duplicate Check Flow

```
User taps "Save to Frappe CRM"
        └── Run duplicate check query (see below)
                ├── No match found → proceed with POST
                └── Match(es) found → show Duplicate Warning Sheet
                        ├── [View Existing]  → open record URL in in-app browser
                        ├── [Update Existing] → PATCH the existing record with new data
                        └── [Save Anyway]  → force create new record (power-user escape hatch)
```

#### Lead Duplicate Check

Query by **email** (strongest signal) then fallback to **mobile + name**:

```
GET /api/resource/CRM Lead
    ?filters=[["email","=","<extracted_email>"]]
    &fields=["name","lead_name","email","mobile_no","organization"]
    &limit=1
```

If email is empty, fallback query:
```
GET /api/resource/CRM Lead
    ?filters=[["mobile_no","=","<mobile>"],["lead_name","like","%<name>%"]]
    &fields=["name","lead_name","email","mobile_no","organization"]
    &limit=1
```

#### Contact Duplicate Check

```
GET /api/resource/Contact
    ?filters=[["email_id","=","<extracted_email>"]]
    &fields=["name","first_name","last_name","company_name","mobile_no"]
    &limit=1
```

Fallback (no email):
```
GET /api/resource/Contact
    ?filters=[["mobile_no","=","<mobile>"],["first_name","like","%<first_name>%"]]
    &fields=["name","first_name","last_name","company_name","mobile_no"]
    &limit=1
```

#### Dart Implementation — `frappe_api_service.dart`

```dart
/// Returns existing record name if duplicate found, else null.
Future<String?> checkDuplicate({
  required String doctype,   // 'CRM Lead' or 'Contact'
  required String? email,
  required String? mobile,
  required String? name,
}) async {
  final endpoint = doctype == 'CRM Lead'
      ? ApiConstants.leadEndpoint
      : ApiConstants.contactEndpoint;

  // Primary: match by email
  if (email != null && email.isNotEmpty) {
    final emailField = doctype == 'CRM Lead' ? 'email' : 'email_id';
    final res = await _dio.get(endpoint, queryParameters: {
      'filters': '[["$emailField","=","$email"]]',
      'fields': '["name"]',
      'limit': 1,
    });
    final data = res.data['data'] as List;
    if (data.isNotEmpty) return data.first['name'] as String;
  }

  // Fallback: match by mobile + name
  if (mobile != null && mobile.isNotEmpty && name != null) {
    final mobileField = 'mobile_no';
    final nameField   = doctype == 'CRM Lead' ? 'lead_name' : 'first_name';
    final res = await _dio.get(endpoint, queryParameters: {
      'filters': '[["$mobileField","=","$mobile"],["$nameField","like","%$name%"]]',
      'fields': '["name"]',
      'limit': 1,
    });
    final data = res.data['data'] as List;
    if (data.isNotEmpty) return data.first['name'] as String;
  }

  return null; // no duplicate
}
```

#### Duplicate Warning Bottom Sheet (UI)

Triggered when `checkDuplicate()` returns a non-null record name. Show:

- ⚠️ Title: **"Duplicate Found"**
- Subtitle: "A [Lead / Contact] with this email / phone already exists in Frappe CRM."
- Existing record summary card (name, company, email pulled from check response)
- Three action buttons:
  - **View Existing** — opens `https://crm.liscosystems.com/crm/leads/<name>` (or `/contacts/`) in WebView / browser
  - **Update Existing** — sends a `PUT /api/resource/<doctype>/<name>` with merged fields
  - **Save Anyway** — bypasses check and creates new record (log this action locally)

#### Update Existing Record

```
PUT /api/resource/CRM Lead/<record_name>
PUT /api/resource/Contact/<record_name>
Content-Type: application/json
Authorization: token 69f98b55b621769:3f6f8f62bdcda76
```

Merge strategy — only overwrite fields that are **currently blank** on the existing record; never overwrite non-empty fields unless user explicitly edits them on the Review Screen.

---

### Error Handling
- `401` → Show "Invalid API credentials" → redirect to Settings
- `409` / duplicate → Treated via pre-flight duplicate check above; should not reach API level
- `422` → Show field-level validation errors from Frappe response
- Network timeout → Show retry option with offline queue (save locally, sync later)

---

## Settings Screen

Fields required from user:

| Setting | Default Value | Description |
|---|---|---|
| Frappe Base URL | `https://crm.liscosystems.com` | Pre-filled; editable |
| API Key | `69f98b55b621769` | Pre-filled; masked display |
| API Secret | `3f6f8f62bdcda76` | Pre-filled; masked display |
| Default Save As | `Lead` | Lead / Contact toggle |
| Default Country | `India` | Pre-fill for parsed cards |
| OCR Language Script | `Latin` | Latin / Devanagari / Chinese |

> Settings fields for Base URL, API Key, and API Secret are **pre-populated** from `ApiConstants` on first launch. Remain editable in case the endpoint changes.

---

## UI/UX Guidelines (Stitch + design.md)

- **Always generate all screens and components using `design.md`** first via Stitch before writing Flutter code
- Use the `stitch-loop` skill for iterative UI refinement
- Design tokens (colors, spacing, radius, typography) come exclusively from `design.md` — no hardcoded values in widget files
- Follow Material 3 (`useMaterial3: true`) as the base
- Dark mode support via `ThemeMode.system`
- Card overlay on camera: semi-transparent with rounded rect cutout matching card aspect ratio
- Micro-animations on: scan success (✓ tick), field confidence highlight fade-in, save button loading state

---

## Dependency List (`pubspec.yaml`)

```yaml
dependencies:
  flutter:
    sdk: flutter

  # Navigation
  go_router: ^14.0.0

  # State Management
  flutter_riverpod: ^2.5.0
  riverpod_annotation: ^2.3.0

  # Camera & Images
  camera: ^0.11.0
  image: ^4.2.0
  image_picker: ^1.1.0

  # OCR
  google_mlkit_text_recognition: ^0.13.0

  # Networking
  dio: ^5.5.0

  # Secure Storage
  flutter_secure_storage: ^9.2.0

  # Utilities
  permission_handler: ^11.3.0
  path_provider: ^2.1.0
  uuid: ^4.4.0

dev_dependencies:
  flutter_lints: ^4.0.0
  riverpod_generator: ^2.4.0
  build_runner: ^2.4.0
```

---

## Permissions

### Android (`AndroidManifest.xml`)
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
```

### iOS (`Info.plist`)
```xml
<key>NSCameraUsageDescription</key>
<string>Used to scan business cards</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Used to select business card images</string>
```

---

## Key Implementation Notes

1. **No TDD** — do not generate test files, do not scaffold `test/` directory
2. **OCR runs on-device** — no cloud vision API; all processing is local via ML Kit
3. **Merge front + back OCR** — concatenate text blocks from both sides before running `card_parser.dart`
4. **Frappe custom fields** — `custom_linkedin`, `custom_card_front_image`, `custom_card_back_image` must be pre-created on the Frappe instance
5. **Name splitting** — when saving as Contact, split `lead_name` into `first_name` + `last_name` using space split (last word = last name)
6. **Image attachment** — upload card images as file attachments to Frappe via `POST /api/method/upload_file`, then link `file_url` in the record
7. **Confidence threshold** — if overall card confidence < 60%, show a warning banner prompting user to re-scan before saving
9. **Duplicate check is mandatory** — `checkDuplicate()` must be awaited before every POST. Skip only when user explicitly chooses "Save Anyway" from the warning sheet.
10. **Merge on update** — when updating an existing record, only patch fields that are blank on the server; never silently overwrite existing data.
