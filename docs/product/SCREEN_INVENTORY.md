# Screen Inventory (Figma Mockup Mapping)

**Status:** Mapped from uploaded `sprintxapp_figma_screenshorts.zip` (14 PNG captures) on `2026-12-24`.

## Purpose and Scope

Authoritative screen-first inventory tying every approved Figma mockup to its SprintX platform, route, phase, components, API dependencies, states, and implementation status.

## Design System Direction (Approved Update)

**Design Terminology:** `Premium Glassmorphism + Soft Neumorphism + Mesh Gradient + 3D Floating Elements`

- **Very 1st Screen Background:** `#050508` (Obsidian black with subtle deep-purple / electric blue / magenta mesh radial glows)
- **Cards & Overlays:** Selective frosted-glass surfaces (`BackdropFilter` blur + translucent hairline border) — never heavy blur on body text or every component so readability stays crisp
- **Buttons:** Soft neumorphic pill interaction (e.g., luminous `"Get Started"` pill CTA on Screen 1)
- **Highlights:** SprintX purple (`#7C3AED`), electric blue (`#2563EB`), and magenta (`#EC4899`)
- **Navigation:** Glass floating bottom navigation bar (`Home`, `4i Path` Option B pill, `Explore`, `Create`, `NC`, `Profile`)
- **Gemstones:** Transparent 3D floating PNG assets (`gem_hero.png`, `gems_cluster.png`)
- **Typography:** `Plus Jakarta Sans + Inter` (default pairing in Settings)

## Phase 2 — Auth & Onboarding Screens (From `screen_01.png` & `screen_02.png`)

| Screen ID | Figma Frame / Name | Platform | Route | Role | Key Components & Actions | API Dependencies | States | Status |
|---|---|---|---|---|---|---|---|---|
| `AUTH-MOB-001` | Splash (`430x932`) | `mobile` | `/` | `visitor` | Centered SprintX logo, `"Where Startups Take Flight! Worldwide"`, next arrow `->` | None | static | `IMPLEMENTED` |
| `AUTH-MOB-002`..`006` | Onboarding Carousel (5 slides) | `mobile` | `/onboarding` | `visitor` | Phone illustration cards, blue→mint bottom sheet, `Skip >>`, `Next >` | None | slide index 0–4 | `IMPLEMENTED` |
| `AUTH-MOB-007` | Welcome To SprintX | `mobile` | `/welcome` | `visitor` | Deep blue curved header, SprintX logo, `Register` (blue), `Sign In` (green) | None | static | `IMPLEMENTED` |
| `AUTH-MOB-008` | Sign in to your Account (`Pro Max - 8`) | `mobile` | `/auth/sign-in` | `visitor` | Email, Password, Remember me, Forgot Password?, Sign In, Google/Facebook buttons, Sign Up link | `POST /api/v1/auth/session` *(Firebase ID token pending config)* | idle, loading, validation error, auth error | `IMPLEMENTED` (UI shell; Firebase SDK pending creds) |
| `AUTH-MOB-009` | Create Your Account (`Pro Max - 9`) | `mobile` | `/auth/register` | `visitor` | First Name, Last Name, Username, Email, Date of Birth (wheel picker from `screen_12`), Phone Number + country code, Password + visibility toggle, Register | `POST /api/v1/auth/session`, `POST /api/v1/onboarding/complete` | idle, loading, validation error, conflict | `IMPLEMENTED` (UI shell; Firebase SDK pending creds) |
| `AUTH-MOB-010` | Forgot Password (`Pro Max - 10`) | `mobile` | `/auth/forgot-password` | `visitor` | Email input, Continue button | Firebase password reset (Phase 2 wiring) | idle, validation error, sent | `IMPLEMENTED` (UI shell) |
| `AUTH-MOB-011` | Email Verification (`Pro Max - 11`) | `mobile` | `/auth/verify-email` | `visitor` | Masked email text, 4-digit OTP input, Resend link, Continue | Custom OTP flow TBD (see Open Questions) | idle, invalid code, resent | `IMPLEMENTED` (UI shell) |
| `AUTH-MOB-012` | Reset Password (`Pro Max - 12`) | `mobile` | `/auth/reset-password` | `visitor` | New Password, Confirm Password, visibility toggles, Done | Firebase reset confirm (pending) | idle, mismatch error | `IMPLEMENTED` (UI shell) |
| `AUTH-MOB-013` | Password Changed (`Pro Max - 13`) | `mobile` | modal on `/auth/reset-password` | `visitor` | Check badge, `"Password Changed Successfully, now you can login"`, Done → `/auth/sign-in` | None | success | `IMPLEMENTED` |
| `AUTH-MOB-014` | Persona & Role Picker (`screen_03` / `screen_07`) | `mobile` | `/onboarding/persona` | `member` | Selectable chips: `Founder`, `Investor`, `Venture Capitalist (VC)`, `Angel Investor`, `Accelerator/Incubator`, `Corporate Innovator`, `Student/Researcher`, `Entrepreneur` | `POST /api/v1/onboarding/complete` | idle, saving, error | `IMPLEMENTED` (UI shell) |

## Phase 3–6 — Future Screens Captured in Figma (`PLANNED`)

| Screen ID | Source Capture | Module / Phase | Summary | Status |
|---|---|---|---|---|
| `SOC-MOB-001` | `screen_04` (`Pro Max - 15`) | Feed (Phase 3) | Home feed, location header, filter chips (`All`, `Founders`, `Investments`, `AIStartups`, `Entrepreneur`), `Trending Articles` / `Connections` tabs | `IMPLEMENTED` (sample state) |
| `SOC-MOB-002` | `screen_04`–`05` (`Pro Max - 19..21`) | Articles (Phase 3) | Article detail view, author header, like/bookmark toggles *(frames 22–24 are blank)* | `IMPLEMENTED` (sample state) |
| `SOC-MOB-003` | `screen_06` (`Pro Max - 41`) | Explore (Phase 3) | Search + `Recommended` & `Your Connections` lists | `IMPLEMENTED` (sample state) |
| `SOC-MOB-004` | `screen_06` (`Pro Max - 42`) | Publish (Phase 3) | Post composer (headline, body, category chips, attachment icons) + live feed cards | `IMPLEMENTED` (sample state) |
| `SOC-MOB-005` | `screen_06`–`07` (`Pro Max - 44, 46, 48, 49, 51, 52`) | Own Profile (Phase 3) | Cyan wave header, `Sprints` progress (`IDEATION → MVP → SEED FUND → READY`), `Bio`, `Articles`, `Discover` | `IMPLEMENTED` (sample state) |
| `SOC-MOB-006` | `screen_07` (`Frame 1410119154`) | Sprint Pitch Detail (Phase 3) | Problem, Solution, Prototype, Market Research, Pilot Programs, Funding, locked Pitchdeck file | `IMPLEMENTED` (sample state) |
| `SOC-MOB-007` | `screen_03` (`Pro Max - 53..56`) | Other User Profile (Phase 3) | `Bio`, `Passion` chips, `Community`, `Portfolio` / Investments | `PLANNED` |
| `COM-MOB-001` | `screen_04` (`Pro Max - 16..18`) | Notifications (Phase 4) | `All`, `Mentions`, `Replies` tabs, Accept/Decline, file chip, swipe-to-archive | `IMPLEMENTED` (sample state) |
| `COM-MOB-002` | Direct Chat (Phase 4) | Messages (Phase 4) | Durable conversation list, composer, delivery checkmarks | `IMPLEMENTED` (sample state) |
| `ECO-MOB-001` | `screen_06`, `screen_09` (`Pro Max - 26, 45`) | Communities / Ecosystem (Phase 5) | Search, `Communities` (`+ Request Join`), `Jobs` (`Apply`), `Hubs` | `IMPLEMENTED` (sample state) |
| `EVT-MOB-001` | `screen_09` (`Pro Max - 27, 30, 32, 33`) | Events (Phase 6) | Upcoming events, invite promo, Event Details sheet *(MapLibre provider pending)* | `IMPLEMENTED` (preview) |
| `PAY-MOB-001` | `screen_10` (`Pro Max - 34..38`) | Checkout (Phase 6) | Razorpay SDK checkout handoff (zero raw card/CVV inputs in app) → booking confirmed | `IMPLEMENTED` (preview) |
| `TKT-MOB-001` | `screen_11` (`Pro Max - 39`) | QR Ticket (Phase 6) | Opaque QR ticket confirmation (`spx_tkt_...`, zero PII/payment data) | `IMPLEMENTED` (preview) |

## Foundation Shells (Phase 1)

| Screen ID | Platform | Route | Status |
|---|---|---|---|
| `FND-MOB-001` | `mobile` | `/foundation` (kept accessible for diagnostics) | `IMPLEMENTED` |
| `FND-WEB-001` | `web-user` | `/` | `IMPLEMENTED` |
| `FND-ADM-001` | `web-admin` | `/` | `IMPLEMENTED` |

## Open Questions Flagged from Figma Review

1. **Duplicate Onboarding Text:** Slides 2 and 3 in `screen_01.png` both say `"Set Up, Connect, And Kickstart Your Startup Journey!"` — confirm intended copy for slide 3.
2. **Social Providers:** Sign-in mockup shows **Google** and **Facebook** (not Apple/Phone). Confirm whether Apple Sign-In (required on iOS when offering social login in App Store review) and Phone OTP should be included.
3. **Password Reset OTP:** `screen_02.png` shows a 4-digit email verification OTP. Firebase Email/Password uses magic links by default — confirm if you want Firebase links or a custom backend+SES OTP flow.
4. **Placeholder Copy in Later Mockups:** `screen_09` contains template labels (`"Find Anything or restaurant..."`, `"International Band Music Concert"`) and `screen_05` frames 22–24 are blank — confirm before Phase 3/6.
5. **Payment Security:** `screen_10` shows raw credit card/CVV inputs and PayPal. Per our approved Razorpay decision, checkout **must** delegate card/UPI capture to Razorpay's SDK checkout rather than collecting raw card data in SprintX forms.

## Related Documents

- [Frontend Architecture](../architecture/FRONTEND_ARCHITECTURE.md)
- [Authentication & Authorization](../security/AUTHENTICATION_AUTHORIZATION.md)
- [User Journeys](USER_JOURNEYS.md)
