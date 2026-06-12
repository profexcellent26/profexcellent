# ProfExcellent — Platform Roadmap & Reality Check

## Executive summary

The specification you provided describes a **full enterprise SaaS product** (LMS + School MIS + HR + Library + Inventory + AI + multi-gateway billing + chat + SMS). Implementing **all 25 modules** with production PHP APIs, SQL, Flutter UI, localization, and tests is **not a single deliverable** — it is **12–24+ months** of work for a small team, or **6–12 months** for a larger one, assuming dedicated backend + mobile + QA.

This document:

1. Aligns the spec with the **current codebase** (Rocket LMS–style Flutter app + `http` + `Dio`).
2. Defines **phased delivery** so you can ship incrementally.
3. Records **intentional deviations** from the spec where migration cost is high.

---

## Current codebase vs spec

| Spec requirement | Current project | Recommendation |
|------------------|-----------------|----------------|
| Base URL `https://app.profexcellent.com/api` | `Constants.baseUrl` → Rocket LMS API | Add env-flavored config; switch when PHP API is live |
| Localization: **easy_localization** + `fr.json` | **gen_l10n** + `app_*.arb` (fr/en/ar) | Keep ARB unless you plan a full migration |
| Navigation: **GoRouter** | Named `MaterialApp` routes | Migrate in a dedicated sprint (large refactor) |
| Material 3 | `useMaterial3: false` in `main.dart` | Enable M3 + theme tokens in a design-system phase |
| Backend PHP + MySQL | External LMS API today | New PHP service is **greenfield**; do not block Flutter on it |
| JWT 15m + refresh 30d | Existing token flow | Implement when new auth API exists |

---

## What is already started in-repo

- **Multi-tenant header hook:** `SchoolTenantContext` + optional `x-school-id` on all `http_handler` and `Dio` requests (ignored by current API until backend supports it).
- **SQL starter:** `docs/sql/01_multitenancy_core.sql` — core SaaS tables (schools, plans, subscriptions, users linkage).

---

## Phase map (recommended order)

### Phase 1 — Foundation (weeks)

1. PHP project scaffold: routing, JWT middleware, `school_id` resolution, CORS.
2. Flutter: env-based `baseUrl`, persist `school_id` after login, role model in JWT claims.
3. Design tokens (colors/typography) without rewriting every screen at once.

### Phase 2 — School core (months)

Students, teachers, classes, sections, timetable, attendance — each needs **DB + API + UI + tests**.

### Phase 3 — Academic

Exams, gradebook, report cards (PDF), admissions.

### Phase 4 — Financial

Fees, payroll, SaaS billing (Stripe/PayPal) — compliance-heavy; involve a finance/legal review.

### Phase 5 — LMS alignment

Keep existing LMS flows; add feature flags per plan.

### Phase 6 — Advanced

Chat, FCM+SMS+email orchestration, inventory, OpenAI features, super-admin analytics.

---

## Module checklist (deliverables per module)

For **each** module, track:

- [ ] MySQL migration / schema
- [ ] PHP: controllers + services + policies (`school_id` + RBAC)
- [ ] OpenAPI or Postman collection
- [ ] Flutter: models, repository, provider, screens
- [ ] `fr` / `en` / `ar` strings (ARB keys)
- [ ] Unit tests (repository/provider)
- [ ] Widget tests (critical flows)

---

## Security notes (non-negotiable)

- Never trust `school_id` from client alone — **resolve tenant from JWT** and match header for defense in depth.
- Rate-limit auth; validate uploads; audit admin actions server-side.
- GDPR: data export + erasure procedures per school.

---

## Next step for Cursor / your team

Pick **one vertical slice**, e.g.:

> “School Admin lists students (paginated) for `school_id` from JWT”

and implement **end-to-end** (SQL + PHP + Flutter list screen) before starting the next module.

This roadmap file should be updated as phases complete.
