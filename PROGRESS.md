# Awelen Community: progress and handover

This file is the project's memory. Read it at the start of every session and update it at the end.

## Latest: live at www.awelencommunity.com (25 December 2026)

- **Opening banner:** "Awelen Community will commence business on April 1, 2027." shows on every page and removes itself on that date (`OPENS` in `site/index.html`).
- **No sample people:** `noSamples()` removes the made-up members, posts and requests. Visitors start signed out.
- **Supabase is connected** (`SUPABASE_CONFIG`). Accounts, visitors, contact messages and request forms go to the database. Admins read messages in Admin › People › Load messages.
- **Done 25 December 2026:** `supabase/migrations/20261225_live_site.sql` was run, and the Site URL in Supabase is now https://www.awelencommunity.com. The script adds `member_state` (each member's courses, eBooks and bookings) and `site_content` (what the Admin portal publishes).
- **Still per browser:** community posts, comments and direct messages between members.
- **Linilis stays on**, by Awele's choice, and still opens the test checkout, which unlocks courses without charging. Real access control needs server-checked payments before 1 April 2027.
- **Paystack:** waiting for Awele's account.

## Where things stand (8 December 2026)

**The live site is now the Awelen Community v3** (the single-file build Awele approved, same as `docs/reference/Awelen_Community_Edited_12.html` with passcode sign-in switched off because the repo is public). It lives in `site/index.html`; `npm run build` copies `site/` to `dist/` for Vercel. The earlier React app stays in `src/` and still builds with `npm run build:react`, but it is no longer what Vercel serves.

**Unlock → Linilis is wired.** Every paid course and eBook carries its own Linilis link (`lnLink`), set by `lnDefaults()` in the v3 file using the codes in `LN_CODES` (they match Linilis › Dashboard › Unlock links › Awelen Entrepreneurs). The link sends the amount, currency, item, email, the Awelen reference and the return address. After paying, Linilis' "Return to the Awelen Community" button comes back to `#/paid/linpay/<ref>?status=success&reference=<Linilis ref>`, which records the payment and unlocks the course. Admin › Money › Payment gateways shows and can change each link.

**Linilis test checkout at `/linili/`.** A copy of the Linilis prototype (test mode, no real money) is served at `/linili/` so the Unlock links work end to end. When Linilis goes live at linilis.com, change `LINILI_BASE` in `site/index.html` (or each link in Admin › Money) and delete `site/linili/`.

**Paystack** still shows "Continue to Paystack" with the preview test buttons until its keys or checkout API are added.

## Earlier status (20 November 2026, React app)

**Phase 3 (learning and payments) is built.** Awele needs to: run the Phase 3 SQL, create the `paystack-verify` Edge Function, and add the Paystack keys (see "Payments setup").
- Course page: full-width course banner, an access box, the current lesson, the course outline with locks and progress, downloads list.
- Access rules (enforced by Supabase, not just the page): free courses start with one click after sign-in; paid courses unlock after payment; AMLD and Executive Presence courses are by application (an admin adds an enrolment with plan `granted`).
- Lessons open one after another. Video (YouTube, Vimeo, Google Drive, Bunny, or a video file), PDF, notes, and written reflections for "quiz" lessons. Media lives in the `lesson_media` table, readable only by enrolled members.
- Payments: Paystack (card, bank, USSD) confirmed on the server by the `paystack-verify` Edge Function, which checks the amount with Paystack before unlocking. Pay in full or by installments (Starting Your New Idea: 3 × ₦18,000; Leading Yourself First: 2 × ₦21,000). Bank transfer and LinPay: the member sends a notice (`payment_requests`); an admin sets status to `confirmed` in Table Editor and the course unlocks automatically.
- My account lists the member's courses with progress.
- Tested: SQL run twice on a local Postgres with Supabase-like roles (payments, installments, double-use of a reference, overpaying, self-enrolment and unpaid lesson access all checked). Pages tested in a browser against stand-ins for Supabase and Paystack.
- Bank details and the LinPay link are empty in `src/data/seed.json` (`payments`). Until filled, the bank-transfer box says to contact us for details.
- Lesson videos and PDFs are not added yet: add rows to `lesson_media` (lesson ids are in `src/data/seed.json`). The admin portal (Phase 5) will make this a simple form.

**Phase 2 (public side) is built.** Awele needs to run the Supabase script once (see "Supabase setup" below).
- Member accounts with Supabase Auth: create account, sign in, forgot password, reset-password page (`/reset-password`), My account page (`/account`), sign out. A profile row is created automatically at sign-up by a database trigger.
- Exit sign-up form for visitors (mouse leaves the top of the window on computers; after 60 seconds or the 4th page on phones). Saved through the `register_visitor` function. Returning visitors and members get "Thanks for visiting again". "Not now" pauses the form for 3 days.
- Welcome page with "How to find your way around" and the 9 community guidelines.
- Announcements read from Supabase (`announcements` table, 4 carried over), with category filters. Falls back to the built-in list if the table is empty.
- Contact page with details and a message form saved to `contact_messages`.
- Links page.
- Tested in a browser against a stand-in for Supabase (the build workspace cannot reach supabase.co). Live check to be done on Vercel.

**Phase 1 (foundation) is done.**
- New React + Vite + TypeScript project, ready for Vercel.
- The look is carried over unchanged: `src/styles/app.css` is the original stylesheet, and components reuse its class names.
- Shell built in React: top bar, home page hero banner (with the photo in the yellow ring), user bar, sidebar with categories, tracks and spaces, and footer.
- Pages: Welcome, every space (headline and description), All tracks, each track with its courses, and each course (title, price, module and lesson count).
- Site content comes from `src/data/seed.json`, exported from the original build.
- Supabase client is set up in `src/lib/supabase.ts`. It reads the URL and key from `.env.production` / `.env.development` (or Vercel environment variables, which take priority).
- The original single-file build (Awelen_Community_Edited_3.html) is the blueprint. It is kept privately by Awele, not in this public repository, because it contains the admin passcode check. Upload it to the session when a phase needs it.

## Next phases

2. **Public side.** Built (see above). Still to add when the admin portal arrives: a screen for reading visitor sign-ups and contact messages (they can be read in Supabase > Table Editor meanwhile).
3. **Learning.** Built (see above). Later: certificates, a Paystack webhook as a backup confirmation, course outlines moved into the database for editing.
4. **Community and special spaces.** Posts, events and bookings, Member database, Affiliates, eBooks, The Crucible Circle, Business Solutions, AMLD, Executive Presence, Peer-Circle.
5. **Admin portal.** Team sign-in through Supabase (admin and editor roles), content editing, people, money, visitors list. Then switch on the locked spaces for public launch.

## Decisions made
- Front end: React + Vite + TypeScript. Back end: Supabase (no NestJS for now).
- Hosting: Vercel, deployed from GitHub. Work happens on branches; `main` is the live version.
- Admin access lives in the footer and opens only after a team sign-in.
- Locked spaces are left open while building; they switch on at public launch.

## Supabase setup
- Project URL: https://gbxdkujdoazifcqcfzdr.supabase.co (publishable key is in `.env.production` and `.env.development`; it is safe to be public).
- Run `supabase/migrations/20261120_phase2_public_side.sql` in Supabase > SQL Editor. Safe to run again. It makes awelenkem@businessarchitectz.com the first admin.
- Authentication > URL Configuration: Site URL `https://the-awelen-communit.vercel.app`, and add `https://the-awelen-communit.vercel.app/**` to Redirect URLs. Needed for the confirmation and password reset links.
- Supabase's built-in email sender is limited to a few emails an hour. Before launch, connect a proper email service (Authentication > Emails > SMTP settings), for example Resend or Brevo.

## Payments setup
1. Run `supabase/migrations/20261120_phase3_learning.sql` in the SQL Editor (after Phase 2).
2. Paystack dashboard > Settings > API Keys: copy the public key (pk_test_ to start) and the secret key (sk_test_).
3. Vercel > Settings > Environment Variables: add `VITE_PAYSTACK_PUBLIC_KEY` = the public key, then redeploy.
4. Supabase > Edge Functions > Secrets: add `PAYSTACK_SECRET_KEY` = the secret key. Never put the secret key in the code or in Vercel.
5. Supabase > Edge Functions > Deploy a new function > Via Editor: name it `paystack-verify`, paste `supabase/functions/paystack-verify/index.ts`, deploy.
6. Test with Paystack's test card, then switch both keys to live ones when ready.

## Setup notes
- Local run: `npm install`, then `npm run dev`.
- Supabase keys: copy `.env.example` to `.env.local` locally, and add the same two values in Vercel under Project Settings > Environment Variables.
- `vercel.json` sends every address to the app, so links like `/track/t-exec` work on refresh.

## Session log
- 2026-12-21: The Nation’s CFO (`ncfo`) gained Module 9, Honest Numbers — Budgets That Neither Pad Nor Pretend (8 lessons, before the capstone; course now 10 modules, 66 lessons plus capstone). `TRACK12_V` bumped to `track12-2026-12-21b`. New download `T12_M9_DL` (Module 9 workbook, starter, 8 tabs), added to existing copies in `migrate14`.
- 2026-12-21: The Nation’s CFO (`ncfo`) gained Module 8, Shortening the Race — Cutting the Cost of Governance (10 lessons, inserted before the capstone in `TRACK12`; course now 9 modules, 58 lessons plus capstone). `TRACK12_V` bumped to `track12-2026-12-21` so saved copies refresh. New download `T12_M8_DL` (Module 8 workbook, starter, 10 tabs) is added to existing copies in `migrate14`.
- 2026-12-20: Added The Nation’s CFO: Running Government Finances Like a Well-Run Enterprise (`ncfo`, Modules 0 to 7 plus a capstone, 49 lessons, $150) to Track 5 straight after The CFO’s Model (`TRACK12` in `site/index.html`, placed once by `c.t12`; added to `T10_ORDER` so fresh copies group it with the track). Track 5 description now mentions government. Linilis unlock code `awl-t5-06`, also added to the test checkout in `site/linili/`; add the same item to the live Linilis product list at linilis.com.
- 2026-12-20: Added The Model Behind the Decision: Financial Modeling for Founders and Business Leaders (`mbtd`, 7 modules, 40 lessons plus a capstone, $100) to Track 2 straight after Financial Intelligence for Leaders (`TRACK11` in `site/index.html`, placed once by `c.t11`). Linilis unlock code `awl-t2-08`, also added to the test checkout in `site/linili/`; add the same item to the live Linilis product list at linilis.com.
- 2026-12-20: New Track 5, CFO Financial Modeling & Strategy (`t-cfo`, after AMLD; Solve is now Track 6). It holds The Sponsor’s CFO (moved from AMLD, keeps Linilis code `awl-t4-03`), The CFO’s Model (`cfom`, $150, `awl-t5-01`) and the four industry courses: Modeling the Factory (`cfo-mfg`), the Hospital (`cfo-hosp`), the Store (`cfo-retail`) and the Bank (`cfo-bank`), $100 each, `awl-t5-02` to `awl-t5-05`. Outlines in `TRACK10` in `site/index.html`; the track is placed once by `migrate20` (`o.cfoV`). Also added to the Linilis test checkout; add the five new items to the live Linilis product list at linilis.com.
- 2026-12-16: Added The Sponsor’s CFO: From Steward to Value Creator (`pecfo`, Modules 0 to 8 plus a capstone, 55 lessons, $150) to Track 4 AMLD as its third course, after Executive Peer Circle (`TRACK9` in `site/index.html`, placed once by `c.t9`; `T4_ORDER` updated). Linilis unlock code `awl-t4-03`, also added to the test checkout in `site/linili/`; add the same item to the live Linilis product list at linilis.com.
- 2026-12-15: Added Protecting What You Build: Risk and Insurance for Founders and Leaders (`risk`, 7 modules, 43 lessons, $150) to Track 2 after Financial Intelligence for Leaders (`TRACK8` in `site/index.html`, placed once by `c.t8`). Linilis unlock code `awl-t2-07`, also added to the test checkout in `site/linili/`; add the same item to the live Linilis product list at linilis.com.
- 2026-12-08: Awele chose to replace the old React app with v3. Live site now serves `site/index.html` (v3, passcode off) with Linilis unlock links on every paid course and eBook, and a Linilis test checkout at `/linili/`. Tested end to end: Unlock → Continue to Linilis → pay → Return → course unlocked. awelen.com Enrol links updated to v3's `#/course/<id>` addresses.
- 2026-11-30: Welcome page in the React app now opens with the first paragraph and "… read more" / "Show less". New reference build `docs/reference/Awelen_Community_Edited_12.html` (public copy, passcode sign-in switched off) with the read-more welcome, the Four Tracks section after it, and Unlock redirecting to Paystack or Linilis with per-Unlock gateway settings in Admin › Money. Next: write the `paystack-checkout` and `linili-checkout` Edge Functions (plus verify) to the contract in `docs/reference/README.md`; bring the new courses into `src/data/seed.json`; then port the Four Tracks section and the gateway redirect into React.
- 2026-11-24: All courses updated track by track in the single-file app (Edited_11) and saved to `docs/reference/` with a JSON export of tracks and courses. Courses now carry USD fees. Next: bring the new courses into `src/data/seed.json` and the database, and add a currency field to payments and `paystack-verify` (the Phase 3 installment plans for Starting Your New Idea and Leading Yourself First no longer apply; those courses were replaced or removed). See `docs/reference/README.md`.
- 2026-11-20: Phase 3 learning and payments built and pushed. Awele ran the Phase 3 SQL (step 1). Paystack (steps 2 to 5) postponed to Monday 23 November; until then only bank transfer / LinPay notices show, which works without Paystack.
- 2026-11-20: Phase 2 public side built and pushed. Awele ran the Supabase script and set URL Configuration. Next: live test on Vercel, then Phase 3 (learning).
- 2026-11-20: Phase 1 foundation built and saved to GitHub (Okonkwo3434/The-Awelen-Communit). Deployed on Vercel by Awele. Next: Phase 2 (public side).
