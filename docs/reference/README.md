# Reference build (updated 30 November 2026)

These two files are the blueprint for bringing the updated courses into the React app.

## Awelen_Community_Edited_12.html
The single-file app with every track, course, module and lesson updated, in the new Mastercard-style VIP look. Open it in a browser to see how things should look and behave. It replaces Edited_11 (still in the git history).

New on 30 November 2026:
- **Welcome page:** the pinned welcome message opens the centre of the page showing only its first paragraph, ending "… read more". Read more opens the full message (how to find your way around, guidelines, sign-off) with "Show less" at the end. The "Four tracks. One journey from idea to boardroom." section sits straight after it, then the eBook library and community activity.
- **Unlock → payment gateway:** Unlock, Buy and Book open the plan chooser (pay once, installments, promo code), then "Continue to Paystack" or "Continue to Linili" (LinPay is now called Linili everywhere). The learner goes to the gateway's checkout page and comes back to `#/paid/<gateway>/<reference>`, where the payment is recorded and the item unlocks. With a Verify API set, the payment is confirmed automatically; without one it waits for Awele to confirm. Cancelled payments say "you have not been charged". With nothing connected, a preview screen with test buttons shows instead.
- **Admin › Money › Payment gateways:** for each gateway, a switch, a Checkout API endpoint, an optional Verify API endpoint, the Paystack public key (Paystack only) and a fallback payment link. Below that, "Gateway for each Unlock" lists every course, paid eBook and paid event, each with its own Paystack and Linili box (API or Link). Empty boxes use the main setting.
- **Checkout API contract** (for the Supabase Edge Functions still to write): the app POSTs JSON `{gateway, reference, amount, amount_minor, currency, email, item, item_type, item_id, callback_url, metadata}` and expects back `authorization_url` (or `checkout_url` / `url`, also accepted inside `data`). The Verify API is called with `GET ?reference=…&gateway=…` and should answer `{status:"success"}` (or `paid: true`).

This is the public copy. The admin passcode check has been taken out, so passcode sign-in is switched off here. Team sign-in through Supabase still works. Awele keeps the full private copy.

## courses-2026-11-24.json
The same course data, exported as JSON so it can go straight into `src/data/seed.json` or the database:
- `tracks`: each track's id, title, description and the order of its courses and spaces.
- `courses`: each course with its modules and lessons, lesson summaries, price and currency. Learner progress and payment records are left out.

## What changed since the Phase 1 seed
- **Track 1, Idea Discovery & Starters:** Idea Discovery, Business Model Development 1 and 2, Understanding Economic Outlook.
- **Track 2, Management Foundation:** Now Run It, Financial Intelligence for Leaders, Winning Choices, Plans That Perform, Built to Scale.
- **Track 3, Driving Change: Transformation & Innovation:** Systems Thinking, Visual Thinking, Design Thinking for Executives, Innovation Culture Shift, Building Sustainable Wealth.
- **Track 4, AMLD:** Executive Presence, Executive Peer Circle, Portfolio Showcase, The Crucible Circle.
- **Removed:** Opportunity Recognition, Leading Yourself First, the old Driving Change course and the old Executive Peer-Circle room.
- **Fees in US dollars** (`currency: "USD"`, pay in full):

  | Course | Fee |
  | --- | --- |
  | Idea Discovery | $50 |
  | Business Model Development 1 | $100 |
  | Business Model Development 2 | $75 |
  | Understanding Economic Outlook | $75 |
  | Now Run It | $50 |
  | Financial Intelligence for Leaders | $100 |
  | Winning Choices | $100 |
  | Plans That Perform | $100 |
  | Built to Scale | $150 |
  | Systems Thinking | $150 |
  | Visual Thinking | $150 |
  | Design Thinking for Executives | $100 |
  | Innovation Culture Shift | $150 |
  | Building Sustainable Wealth | $100 |
  | Executive Presence Foundation | $150 |
  | Executive Peer Circle | $150 |

  Paystack needs USD switched on for the account before dollar payments work. The `paystack-verify` function and the payment tables also need a currency field.
