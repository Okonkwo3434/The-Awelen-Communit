-- Awelen Community: register the 10 newer courses (1 December 2026).
-- Paste this whole file into Supabase > SQL Editor and press Run. Safe to run again.
-- Nothing is deleted. Existing courses are not changed.
--
-- These courses are priced in US dollars, so courses gets a currency column (naira stays the default).
-- Installments for them switch on with the dollar checkout; until then they are pay in full.

alter table public.courses add column if not exists currency text not null default 'NGN';
alter table public.courses drop constraint if exists courses_currency_check;
alter table public.courses add constraint courses_currency_check check (currency in ('NGN','USD'));

insert into public.courses (id, title, mode, price, inst_n, inst_amt, currency) values
  ('appr',    'The Apprenticeship Road: From Apprentice to Master Trader', 'paid',  25, 1, 0, 'USD'),
  ('bmd2',    'Business Model Development 2: Testing and Evolving Your Business Model', 'paid', 75, 1, 0, 'USD'),
  ('stepup',  'Stepping Up: From Great at the Work to Great at Leading It', 'paid', 100, 1, 0, 'USD'),
  ('run',     'Now Run It: Management Foundations for Founders and New Leaders', 'paid', 50, 1, 0, 'USD'),
  ('plan',    'Plans That Perform: Strategic Planning That Turns Choices into Results', 'paid', 100, 1, 0, 'USD'),
  ('systems', 'Systems Thinking for Leaders and Policymakers', 'paid', 150, 1, 0, 'USD'),
  ('design',  'Design Thinking for Executives', 'paid', 100, 1, 0, 'USD'),
  ('culture', 'Innovation Culture Shift', 'paid', 150, 1, 0, 'USD'),
  ('decide',  'Deciding in the Fog: Head, Heart, Models and Tools for Leaders in Complexity', 'paid', 150, 1, 0, 'USD'),
  ('peerc',   'Executive Peer Circle', 'paid', 150, 1, 0, 'USD')
on conflict (id) do nothing;

-- Same payment function as Phase 3, plus one guard: a naira card payment can't unlock a dollar course.
-- The one place where money unlocks a course. Returns the updated enrolment.
create or replace function public.apply_payment(p_user uuid, p_course text, p_amount integer, p_gateway text, p_reference text, p_raw jsonb default null)
returns public.enrollments language plpgsql security definer set search_path = public as $$
declare c public.courses; e public.enrollments; v_plan text; v_due integer;
begin
  select * into c from public.courses where id = p_course;
  if not found or c.mode <> 'paid' then raise exception 'Course % does not take payments', p_course; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'Invalid amount'; end if;
  -- Paystack is checked in naira. Dollar-priced courses must not be unlocked by a naira card payment.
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
revoke all on function public.apply_payment(uuid,text,integer,text,text,jsonb) from public, anon, authenticated;
grant execute on function public.apply_payment(uuid,text,integer,text,text,jsonb) to service_role;

-- Check: should list all 10.
select id, title, price, currency from public.courses
where id in ('appr','bmd2','stepup','run','plan','systems','design','culture','decide','peerc') order by id;
