# Flutter Web bootstrap (`app/web/`)

This directory holds **only** the Flutter Web shell Flutter tooling expects when you run or build the app from `app/`:

- `index.html` — entry HTML (base href, meta, icons reference).
- `manifest.json`, `favicon.png`, `icons/` — PWA-style assets for the **Flutter** web app.

It is **not** the public marketing website.

## Marketing site (static HTML)

The product brochure / SEO site lives at **repository root**:

- `website/` — standalone HTML, CSS, and JS (no Flutter).

## Separation rules

1. **Do not** import anything under `website/` from Dart code; it is not part of the Flutter asset bundle.
2. **Do not** point marketing pages at in-app hash routes unless you intentionally deep-link into the Flutter app; keep institutional links on normal HTTPS URLs under your hosting domain.
3. Flutter-specific marketing assets compiled into the app belong under `app/assets/` and are declared in `app/pubspec.yaml`.
