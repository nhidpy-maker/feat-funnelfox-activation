# Marketing landing page — design + animation knowhow

> Source: `Languoso-Website-0306/` — chiefly `Homepage-juan.html` (current build, all CSS/JS
> inline) and `uploads/website-gsap-plan.md`. A static design export, not a deployed site. The
> *copy and mockups* are real; the GSAP layer is a **build plan**, only partly implemented.

## Design tokens (the website's own system)

Defined in `Homepage-juan.html` `:root` (lines 18–30):

- **Brand = a blue ramp** (NOT the app's indigo — see `CONFLICTS.md`):
  `--blue #1D9BF5`, `--blue-dark #1A90E5`, `--blue-light #98D3FD`. Components also use `#3EA5EF`.
- Background `--bg #F1F5FD`; bubble tints `#C2D6DD` / `#98D3FD` / `#41A7F0`.
- Accents: gold `--gold #FFC943` (+ `#FFA839` / `#ED9928`), error `--red #FC4755`.
- Text ramp: `#121212 → #262626 → #454545 → #656565 → #878787 → #9DB2CE` (dark→subtle).
- Borders `#CFD7EA`; surfaces `#fff` / `#EEF3F8`.
- Font `--font: 'Bricolage Grotesque'` (7 self-hosted TTF weights 200–800) — **agrees with the
  production contract's font.**
- Radii `--r-sm 8 / md 12 / lg 16 / xl 20 / pill 24` — **matches `tokens.json` radius scale.**
- **Signature button shadow** (worth keeping — a layered inset "claymorphism" look reused in the
  iOS `BtnPrimary`):
  ```
  inset -12px -8px 24px rgba(255,255,255,.5),
  0 8px 12px rgba(51,170,255,.3),
  inset 3px 6px 10px rgba(26,144,229,.6),
  inset -3px -3px 1px rgba(244,254,255,.5)
  ```
  The exact same shadow appears in `ui_kits/components.jsx` `BtnPrimary` — so the web and the
  iOS design language share this button treatment.
- Card shadow `0 4px 24px rgba(0,0,0,.05)` ≈ production `shadow.card` (`#000` @ .05, y4, r14).

Dark immersive sections (`.s-speak`, `.s-cta`) use deep navy gradients
(`#0a1628→#0d2044→#061224`) with radial blue glows — the same dark-navy world as the production
`color.component.quiz` stack (`backgroundTop #061226`). Animated floating "bg-bubble" blobs
(blurred translucent circles, CSS keyframes) provide the light-section ambience.

## Landing page structure + copy (HSSBC framework)

Section order in `Homepage-juan.html` (each `<h2 class="section-title">`):

1. **Hero** — "Adapted to your &lt;typing word&gt;" (JS typewriter on `.typing-word`), stat row
   **10,000+** / **4.8★** / **300+** (count-up on scroll), phone mockup.
2. **"Four steps. Every lesson."** — eyebrow "See it in action"; the lesson loop.
3. **IELTS band** — "Know the band you'd actually score." — animated band number → **7.5**.
4. **6-dimension scoring** — "Six dimensions. One combined band." — 6 stat bars with demo values
   `20/50/100/70/70/70` and per-bar demo colours
   (`#A78BFA #F97316 #06B6D4 #FB7185 #4ADE80 #E879F9`). These map to the app's D1–D6.
5. **"Practice with Jamie. Zero judgment."** — the mascot, named **Jamie** here (note: the
   `web-mascot` prototype named it *Reed*, and the production specs just say "mascot" — naming is
   inconsistent across sources; see `CONFLICTS.md`).
6. **"Adapts to you. Not a fixed course."** — the adaptive learning path.
7. **"Every conversation you'll ever need."** — scenario tree (planned signature MotionPath
   animation; marketing says 200+/300+ scenarios depending on the section).
8. **"Goals reached. Receipts inside."** — the report/dashboard.
9. **FAQ** "Questions, answered." → **CTA** "Set your deadline. Get scored on day one."

## GSAP animation plan (`uploads/website-gsap-plan.md`)

A thorough per-section technique map for the *intended* animation layer (≈18h of work,
prioritized P0–P3). Worth keeping as a **playbook** if/when the real marketing site is built:

- **Global:** register ScrollTrigger, ScrollSmoother, SplitText, MotionPathPlugin, Flip,
  CustomEase, DrawSVGPlugin. Two brand `CustomEase` curves (`brandIn`/`brandOut`) +
  `gsap.defaults({ease:"brandOut", duration:0.8})` for a consistent motion identity.
  `ScrollSmoother.create({smooth:1.2, effects:true})` for page-wide smooth scroll.
- **Signature moments:** SplitText word-stagger hero headline; **count-up numbers** for the IELTS
  band + the 6 score bars (`drawSVG` ring + width tweens, `ScrollTrigger.batch` for stagger);
  **Flip** for the scenario/mascot carousel morph; **MotionPath + DrawSVG** "tree draws itself"
  for the scenario tree (called the page's signature animation); logo marquee + stat counters.
- **Perf patterns worth copying:** `force3D` on animated elements; set `will-change` only
  `onStart`→reset `onComplete`; `ScrollTrigger.batch` to batch DOM reads/writes; **disable all
  ScrollTriggers under 768px** to cut mobile work.
- **Accessibility:** everything lives inside a `gsap.matchMedia()` block keyed on
  `prefers-reduced-motion` — reduced → kill animations entirely.
- License note: GSAP club plugins became **free (May 2025)** after the Webflow acquisition — no
  Club membership needed.

> What the HTML *actually* ships today is lighter: a typewriter headline, IntersectionObserver
> `.reveal` fade-ins, `data-target` count-up stats, a scroll-progress bar, and CSS bubble
> animations. The full GSAP stack above is aspirational.

## `ui_kits/*.jsx` — iOS screen snapshots (not the website runtime)

`components.jsx` (StatusBar, BottomNav, BgEffect, BtnPrimary/Secondary, ProBadge),
`screens-home.jsx`, `screens-other.jsx` are **React renders of the iOS app screens**, exported as
design reference. They reuse the same blue token set (`primary #3EA5EF`, `bg #F1F5FD`, gold
`#FFC943`) and the layered button shadow. The `BottomNav` tabs are **Home / Explore / Report** —
matching the production feature set. Useful as a visual cross-check of the iOS design, not as web
components to ship.

## Open-Design handoff (`DESIGN-HANDOFF.md` / `DESIGN-MANIFEST.json`)

Generic Open-Design export scaffolding. The reusable parts: a **2025–2026 responsive viewport
matrix** to validate against (360×800, 390×844, 430×932, 600×960, 820×1180, 1024×768, 1366×768,
1440×900, 1920×1080, all "no horizontal scroll"), a **token-extraction-before-components** rule,
and a **screen-file-first** policy (each surface = its own route; don't merge landing + app
screens). Note its "color contract" warns against beige/cream/peach washes — consistent with the
cool blue palette. Treat this as process guidance, not a Languoso-specific contract.
