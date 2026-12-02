-- =============================================================================
-- ÁXIS FINANCE — Schema SQL para Sincronização Multi-aparelho no Supabase
-- =============================================================================
-- Como usar (100% gratuito no plano Free do Supabase):
-- 1. Crie um projeto gratuito em https://supabase.com
-- 2. Abra "SQL Editor" -> "New query"
-- 3. Cole todo este script e clique em "Run"
-- 4. Em "Project Settings -> API", copie a Project URL e a Anon Key
-- 5. Cole no aplicativo (Configurações -> Sincronização em Nuvem) e crie sua conta
--    com o mesmo e-mail/senha no PC do trabalho, PC de casa e Celular Android!
-- =============================================================================

create extension if not exists "pgcrypto";

-- Helper para atualizar updated_at automaticamente se desejado
create or replace function public.axis_touch_updated_at()
returns trigger as $$
begin
  if new.updated_at is null then
    new.updated_at = timezone('utc', now());
  end if;
  return new;
end;
$$ language plpgsql;

-- 1. Categorias
create table if not exists public.axis_categories (
  id text not null,
  user_id uuid not null default auth.uid(),
  name text not null,
  type text not null check (type in ('expense', 'income')),
  icon_key text not null,
  color_hex text not null,
  budget_group text not null default 'wants',
  is_default boolean not null default false,
  sort_order integer not null default 0,
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  primary key (user_id, id)
);

-- 2. Subcategorias
create table if not exists public.axis_subcategories (
  id text not null,
  user_id uuid not null default auth.uid(),
  category_id text not null,
  name text not null,
  icon_key text not null,
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  primary key (user_id, id)
);

-- 3. Contas e Cartões
create table if not exists public.axis_accounts (
  id text not null,
  user_id uuid not null default auth.uid(),
  name text not null,
  type text not null,
  institution text not null default '',
  closing_day integer,
  due_day integer,
  credit_limit double precision not null default 0,
  initial_balance double precision not null default 0,
  color_hex text not null default '#10B981',
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  primary key (user_id, id)
);

-- 4. Lançamentos e Parcelamentos
create table if not exists public.axis_transactions (
  id text not null,
  user_id uuid not null default auth.uid(),
  description text not null,
  amount double precision not null,
  type text not null check (type in ('expense', 'income')),
  date text not null,
  due_date text not null,
  paid_date text,
  is_paid boolean not null default true,
  category_id text not null,
  subcategory_id text,
  account_id text,
  payment_method text not null default 'pix',
  installment_group_id text,
  installment_number integer,
  installment_total integer,
  is_recurring boolean not null default false,
  source text not null default 'manual',
  notes text not null default '',
  external_hash text,
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  primary key (user_id, id)
);

-- 5. Orçamentos
create table if not exists public.axis_budgets (
  id text not null,
  user_id uuid not null default auth.uid(),
  month_key text not null,
  category_id text not null,
  subcategory_id text,
  limit_amount double precision not null,
  rollover boolean not null default false,
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  primary key (user_id, id)
);

-- 6. Holerite CLT
create table if not exists public.axis_payroll_profiles (
  id text not null,
  user_id uuid not null default auth.uid(),
  title text not null,
  gross_salary double precision not null default 0,
  other_taxable_income double precision not null default 0,
  dependents_count integer not null default 0,
  alimony_deduction double precision not null default 0,
  vr_benefit double precision not null default 0,
  vr_deduction double precision not null default 0,
  vr_deduction_percent double precision not null default 0,
  va_benefit double precision not null default 0,
  va_deduction double precision not null default 0,
  health_plan_deduction double precision not null default 0,
  health_plan_unit_value double precision not null default 0,
  health_plan_lives integer not null default 1,
  health_plan_copay double precision not null default 0,
  dental_plan_deduction double precision not null default 0,
  dental_plan_unit_value double precision not null default 0,
  dental_plan_lives integer not null default 1,
  vt_enabled boolean not null default false,
  vt_received double precision not null default 0,
  other_deductions double precision not null default 0,
  other_non_taxable_benefits double precision not null default 0,
  auto_include_consignado boolean not null default true,
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  primary key (user_id, id)
);

-- 7. Investimentos e Caixinhas CDI
create table if not exists public.axis_investments (
  id text not null,
  user_id uuid not null default auth.uid(),
  name text not null,
  institution text not null,
  type text not null,
  current_balance double precision not null default 0,
  monthly_contribution double precision not null default 0,
  cdi_percentage double precision not null default 100,
  rate_mode text not null default 'cdi',
  monthly_rate_percent double precision not null default 0,
  count_business_days_only boolean not null default true,
  tax_exempt boolean not null default false,
  start_date text not null,
  goal_amount double precision not null default 0,
  liquidity text not null default 'diaria',
  notes text not null default '',
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  primary key (user_id, id)
);

-- 8. Dívidas (Negativadas, Financiamentos, Consignado CLT)
create table if not exists public.axis_debts (
  id text not null,
  user_id uuid not null default auth.uid(),
  debt_kind text not null check (debt_kind in ('negativada', 'financing', 'consignado')),
  title text not null,
  creditor text not null,
  original_amount double precision not null default 0,
  current_balance double precision not null default 0,
  settlement_offer double precision,
  interest_rate_monthly double precision not null default 0,
  amortization_system text not null default 'price',
  total_installments integer not null default 1,
  paid_installments integer not null default 0,
  installment_amount double precision not null default 0,
  due_day integer not null default 10,
  start_date text not null,
  default_date text,
  status text not null default 'active',
  contract_code text not null default '',
  notes text not null default '',
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  primary key (user_id, id)
);

-- 9. Parâmetros Financeiros Globais (CDI, Selic, Regra 50/30/20)
create table if not exists public.axis_preferences (
  id text not null,
  user_id uuid not null default auth.uid(),
  cdi_annual_rate double precision not null default 14.15,
  selic_annual_rate double precision not null default 14.25,
  budget_rule_needs double precision not null default 50,
  budget_rule_wants double precision not null default 30,
  budget_rule_savings double precision not null default 20,
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  primary key (user_id, id)
);

-- Row Level Security (RLS): cada usuário acessa exclusivamente seus próprios dados
alter table public.axis_categories enable row level security;
alter table public.axis_subcategories enable row level security;
alter table public.axis_accounts enable row level security;
alter table public.axis_transactions enable row level security;
alter table public.axis_budgets enable row level security;
alter table public.axis_payroll_profiles enable row level security;
alter table public.axis_investments enable row level security;
alter table public.axis_debts enable row level security;
alter table public.axis_preferences enable row level security;

create policy "axis_categories_owner" on public.axis_categories
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "axis_subcategories_owner" on public.axis_subcategories
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "axis_accounts_owner" on public.axis_accounts
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "axis_transactions_owner" on public.axis_transactions
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "axis_budgets_owner" on public.axis_budgets
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "axis_payroll_profiles_owner" on public.axis_payroll_profiles
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "axis_investments_owner" on public.axis_investments
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "axis_debts_owner" on public.axis_debts
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "axis_preferences_owner" on public.axis_preferences
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Índices para performance em sincronizações incrementais
create index if not exists idx_axis_tx_updated on public.axis_transactions (user_id, updated_at);
create index if not exists idx_axis_tx_date on public.axis_transactions (user_id, due_date);
create index if not exists idx_axis_debts_updated on public.axis_debts (user_id, updated_at);
create index if not exists idx_axis_inv_updated on public.axis_investments (user_id, updated_at);

-- Migração segura para bancos já existentes (idempotente)
alter table public.axis_payroll_profiles
  add column if not exists vr_deduction_percent double precision not null default 0,
  add column if not exists health_plan_unit_value double precision not null default 0,
  add column if not exists health_plan_lives integer not null default 1,
  add column if not exists health_plan_copay double precision not null default 0,
  add column if not exists dental_plan_unit_value double precision not null default 0,
  add column if not exists dental_plan_lives integer not null default 1;

alter table public.axis_investments
  add column if not exists rate_mode text not null default 'cdi',
  add column if not exists monthly_rate_percent double precision not null default 1.0,
  add column if not exists count_business_days_only boolean not null default true;
