# Lisco Scanner — Design System

This file is the source of truth for UI tokens and component patterns used by the app.

## Tokens

### Color
- **brandPrimary**: #2B59FF
- **brandSecondary**: #00B3A4
- **danger**: #D64545
- **warning**: #D97706
- **success**: #16A34A
- **surface**: Material 3 surface defaults (derive from `ColorScheme`)
- **outline**: `ColorScheme.outline`

### Typography
- Use Material 3 typography as base; override only weights/sizes where needed.

### Spacing
- **xs**: 8
- **sm**: 12
- **md**: 16
- **lg**: 24
- **xl**: 32

### Radius
- **sm**: 12
- **md**: 16
- **lg**: 24

## Components

### PrimaryButton
- Full-width by default
- Uses `brandPrimary`
- Shows loading spinner when busy

### FieldTile
- Label (small, secondary)
- Value (body)
- Trailing edit affordance
- Supports warning highlight for low confidence

### SaveTypeSelector
- Segmented control (Lead / Contact)

## Screens

### Settings
- Form with Base URL, API Key, API Secret
- Mask secrets, allow reveal

### Scan
- Camera preview with card overlay cutout
- Manual capture, optional auto-capture when sharpness is high

### Review & Edit
- Image preview (front/back)
- Editable extracted fields with confidence highlights
- “Save to Frappe CRM” CTA

