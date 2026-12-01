-- Awelen Community: courses in US dollars, matching the Edited_12 build (1 December 2026).
-- Paste this whole file into Supabase > SQL Editor and press Run. Safe to run again.
-- Supabase may warn about "destructive operations": that is the "drop ... if exists" lines that replace
-- the payment function with the dollar-ready version. No table, course, enrolment or payment is deleted.
--
-- What it does
-- 1. Money columns take cents (numeric), so installments such as 3 x $9.17 can be stored.
-- 2. Courses get a currency column (USD for every course; naira stays available).
-- 3. Every course from Edited_12 is added or updated: title, paid/application, fee and installments.
-- 4. The three courses removed in Edited_12 (Opportunity Recognition, Leading Yourself First, the old
--    Driving Change) are kept in the table, so any history stays, but they stop taking payments.
-- 5. The payment function accepts cents and refuses a naira card payment for a dollar course.

-- 1. Money in cents
alter table public.courses          alter column price      type numeric(12,2);
alter table public.courses          alter column inst_amt   type numeric(12,2);
alter table public.enrollments      alter column amount_due  type numeric(12,2);
alter table public.enrollments      alter column amount_paid type numeric(12,2);
alter table public.payments         alter column amount      type numeric(12,2);
alter table public.payment_requests alter column amount      type numeric(12,2);

-- 2. Currency
alter table public.courses add column if not exists currency text not null default 'NGN';
alter table public.courses drop constraint if exists courses_currency_check;
alter table public.courses add constraint courses_currency_check check (currency in ('NGN','USD'));

-- 3. Courses, fees and installments (USD), as in Edited_12 and on awelen.com
insert into public.courses (id, title, mode, price, inst_n, inst_amt, currency) values
  ('idea', 'Idea Discovery', 'paid', 50, 3, 18.34, 'USD'),
  ('appr', 'The Apprenticeship Road: From Apprentice to Master Trader', 'paid', 25, 3, 9.17, 'USD'),
  ('snb', 'Business Model Development 1: Designing Your Business Model', 'paid', 100, 3, 36.67, 'USD'),
  ('bmd2', 'Business Model Development 2: Testing and Evolving Your Business Model', 'paid', 75, 3, 27.5, 'USD'),
  ('econ', 'Understanding Economic Outlook', 'paid', 75, 3, 27.5, 'USD'),
  ('stepup', 'Stepping Up: From Great at the Work to Great at Leading It', 'paid', 100, 3, 36.67, 'USD'),
  ('run', 'Now Run It: Management Foundations for Founders and New Leaders', 'paid', 50, 3, 18.34, 'USD'),
  ('fin', 'Financial Intelligence for Leaders', 'paid', 100, 3, 36.67, 'USD'),
  ('strat', 'Winning Choices: Strategy for Leaders Who Want to Stand Apart', 'paid', 100, 3, 36.67, 'USD'),
  ('plan', 'Plans That Perform: Strategic Planning That Turns Choices into Results', 'paid', 100, 3, 36.67, 'USD'),
  ('scale', 'Built to Scale: Structure, Systems and People for Growing Organisations', 'paid', 150, 3, 55, 'USD'),
  ('systems', 'Systems Thinking for Leaders and Policymakers', 'paid', 150, 3, 55, 'USD'),
  ('visual', 'Visual Thinking for Leaders', 'paid', 150, 3, 55, 'USD'),
  ('design', 'Design Thinking for Executives', 'paid', 100, 3, 36.67, 'USD'),
  ('culture', 'Innovation Culture Shift', 'paid', 150, 3, 55, 'USD'),
  ('decide', 'Deciding in the Fog: Head, Heart, Models and Tools for Leaders in Complexity', 'paid', 150, 3, 55, 'USD'),
  ('wealth', 'Building Sustainable Wealth: From Breakthrough to Legacy', 'paid', 100, 3, 36.67, 'USD'),
  ('amld-strategy', 'Strategy & Business Model Renewal', 'application', 0, 1, 0, 'USD'),
  ('amld-finance', 'Financial Leadership & Capital', 'application', 0, 1, 0, 'USD'),
  ('amld-leaders', 'Leading Leaders & Building Teams', 'application', 0, 1, 0, 'USD'),
  ('amld-ops', 'Operations, Systems & Digital Transformation', 'application', 0, 1, 0, 'USD'),
  ('amld-growth', 'Growth, Markets & Partnerships', 'application', 0, 1, 0, 'USD'),
  ('amld-turn', 'Turnaround, Risk & Governance', 'application', 0, 1, 0, 'USD'),
  ('ep-found', 'Executive Presence Foundation', 'paid', 150, 3, 55, 'USD'),
  ('ep-cohort', 'Executive Presence Cohort', 'application', 0, 1, 0, 'USD'),
  ('peerc', 'Executive Peer Circle', 'paid', 150, 3, 55, 'USD')
on conflict (id) do update set
  title = excluded.title, mode = excluded.mode, price = excluded.price,
  inst_n = excluded.inst_n, inst_amt = excluded.inst_amt, currency = excluded.currency, updated_at = now();

-- 4. Retired courses stop taking payments
update public.courses set mode = 'application', updated_at = now()
where id in ('opp','lead','change') and mode <> 'application';

-- 5. Payment function in cents, with the currency guard
drop function if exists public.apply_payment(uuid,text,integer,text,text,jsonb);
-- The one place where money unlocks a course. Returns the updated enrolment.
create or replace function public.apply_payment(p_user uuid, p_course text, p_amount numeric, p_gateway text, p_reference text, p_raw jsonb default null)
returns public.enrollments language plpgsql security definer set search_path = public as $$
declare c public.courses; e public.enrollments; v_plan text; v_due numeric;
begin
  select * into c from public.courses where id = p_course;
  if not found or c.mode <> 'paid' then raise exception 'Course % does not take payments', p_course; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'Invalid amount'; end if;
  -- Paystack is checked in naira. A naira card payment must never unlock a dollar course.
  if p_gateway = 'Paystack' and c.currency <> 'NGN' then raise exception 'Course % is priced in %, not naira', p_course, c.currency; end if;

  select * into e from public.enrollments where user_id = p_user and course_id = p_course for update;
  if not found or e.plan in ('free','granted') then
    -- First payment: full price, or the first installment
    if p_amount >= c.price then v_plan := 'full'; v_due := c.price;
    elsif c.inst_n > 1 and c.inst_amt > 0 and p_amount >= c.inst_amt then v_plan := 'installments'; v_due := c.inst_n * c.inst_amt;
    else raise exception 'Amount % is below the price for %', p_amount, p_course; end if;
  else
    if e.amount_paid >= e.amount_due then raise exception 'Course % is already fully paid', p_course; end if;
    -- Later installment: at least one installment, or whatever is left
    if p_amount < least(c.inst_amt, greatest(e.amount_due - e.amount_paid, 1)) then
      raise exception 'Amount % is below the installment for %', p_amount, p_course;
    end if;
  end if;

  insert into public.payments (user_id, course_id, reference, gateway, amount, raw)
  values (p_user, p_course, p_reference, p_gateway, p_amount, p_raw);   -- unique reference: a payment can't be used twice

  insert into public.enrollments (user_id, course_id, plan, amount_due, amount_paid)
  values (p_user, p_course, coalesce(v_plan, 'full'), coalesce(v_due, p_amount), p_amount)
  on conflict (user_id, course_id) do update
    set plan = coalesce(v_plan, public.enrollments.plan),
        amount_due = coalesce(v_due, public.enrollments.amount_due),
        amount_paid = case when v_plan is null then public.enrollments.amount_paid + p_amount else p_amount end
  returning * into e;
  return e;
end $$;
revoke all on function public.apply_payment(uuid,text,numeric,text,text,jsonb) from public, anon, authenticated;
grant execute on function public.apply_payment(uuid,text,numeric,text,text,jsonb) to service_role;

-- Check: every course with its fee. Expect 26 USD courses (plus the 3 retired ones).
select id, mode, price, inst_n, inst_amt, currency from public.courses order by currency desc, id;
