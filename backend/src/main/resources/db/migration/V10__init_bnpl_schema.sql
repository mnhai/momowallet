-- V10: Buy Now Pay Later (BNPL) & Payment Services Schema (BNPL-01..05, BR-24..BR-32, ASM-01)

-- 1. BNPL Profiles Table
CREATE TABLE IF NOT EXISTS bnpl_profiles (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE RESTRICT,
    credit_limit BIGINT NOT NULL DEFAULT 2000000 CHECK (credit_limit >= 0),
    available_limit BIGINT NOT NULL DEFAULT 2000000 CHECK (available_limit >= 0 AND available_limit <= credit_limit),
    status VARCHAR(32) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'RESTRICTED', 'CLOSED', 'PENDING_REVIEW', 'SUSPENDED', 'REJECTED')),
    billing_day INT NOT NULL DEFAULT 1 CHECK (billing_day BETWEEN 1 AND 28),
    due_day INT NOT NULL DEFAULT 10 CHECK (due_day BETWEEN 1 AND 28),
    terms_version VARCHAR(32) DEFAULT '1.0',
    terms_accepted_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    restricted_since TIMESTAMP WITH TIME ZONE NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_bnpl_profiles_user_id ON bnpl_profiles(user_id);
CREATE INDEX IF NOT EXISTS idx_bnpl_profiles_status ON bnpl_profiles(status);

-- 2. Payment Services Table
CREATE TABLE IF NOT EXISTS payment_services (
    id UUID PRIMARY KEY,
    code VARCHAR(64) NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    category VARCHAR(64) NOT NULL,
    icon VARCHAR(255),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    bnpl_supported BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_payment_services_active_bnpl ON payment_services(is_active, bnpl_supported);

-- Seed 4 predefined payment services
INSERT INTO payment_services (id, code, name, category, icon, is_active, bnpl_supported, created_at)
VALUES
    ('20000000-0000-0000-0000-000000000001', 'PHONE_TOPUP', 'Nạp tiền điện thoại', 'TELCO', 'phone_android', TRUE, TRUE, CURRENT_TIMESTAMP),
    ('20000000-0000-0000-0000-000000000002', 'EVN_ELECTRICITY', 'Thanh toán tiền điện EVN', 'UTILITY_ELECTRICITY', 'bolt', TRUE, TRUE, CURRENT_TIMESTAMP),
    ('20000000-0000-0000-0000-000000000003', 'WATER_SUPPLY', 'Thanh toán tiền nước sinh hoạt', 'UTILITY_WATER', 'water_drop', TRUE, TRUE, CURRENT_TIMESTAMP),
    ('20000000-0000-0000-0000-000000000004', 'INTERNET_BILL', 'Thanh toán cước Internet', 'INTERNET', 'wifi', TRUE, TRUE, CURRENT_TIMESTAMP);

-- 3. BNPL Debts Table
CREATE TABLE IF NOT EXISTS bnpl_debts (
    id UUID PRIMARY KEY,
    profile_id UUID NOT NULL REFERENCES bnpl_profiles(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    original_amount BIGINT NOT NULL CHECK (original_amount > 0),
    remaining_amount BIGINT NOT NULL CHECK (remaining_amount >= 0 AND remaining_amount <= original_amount),
    fee_amount BIGINT NOT NULL DEFAULT 0 CHECK (fee_amount >= 0),
    fee_paid BIGINT NOT NULL DEFAULT 0,
    transaction_id UUID REFERENCES transactions(id),
    service_code VARCHAR(64),
    billing_cycle VARCHAR(32),
    due_date DATE NOT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'OVERDUE', 'PAID')),
    is_overdue BOOLEAN NOT NULL DEFAULT FALSE,
    paid_at TIMESTAMP WITH TIME ZONE NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_bnpl_debts_profile ON bnpl_debts(profile_id);
CREATE INDEX IF NOT EXISTS idx_bnpl_debts_user_status ON bnpl_debts(user_id, status);
CREATE INDEX IF NOT EXISTS idx_bnpl_debts_due_date ON bnpl_debts(due_date);

-- 4. BNPL Repayment Quotes Table
CREATE TABLE IF NOT EXISTS bnpl_repayment_quotes (
    id UUID PRIMARY KEY,
    profile_id UUID NOT NULL REFERENCES bnpl_profiles(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    method VARCHAR(32) NOT NULL CHECK (method IN ('DUE', 'FULL', 'PARTIAL')),
    requested_amount BIGINT NOT NULL,
    actual_amount BIGINT NOT NULL,
    debts_hash VARCHAR(128) NOT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'CONSUMED', 'EXPIRED')),
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_bnpl_quotes_user_status ON bnpl_repayment_quotes(user_id, status);

-- 5. BNPL Repayments Table
CREATE TABLE IF NOT EXISTS bnpl_repayments (
    id UUID PRIMARY KEY,
    profile_id UUID NOT NULL REFERENCES bnpl_profiles(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    quote_id UUID NOT NULL REFERENCES bnpl_repayment_quotes(id),
    amount BIGINT NOT NULL CHECK (amount > 0),
    source_type VARCHAR(32) NOT NULL DEFAULT 'WALLET',
    transaction_id UUID REFERENCES transactions(id),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_bnpl_repayments_user ON bnpl_repayments(user_id);
CREATE INDEX IF NOT EXISTS idx_bnpl_repayments_profile ON bnpl_repayments(profile_id);

-- 6. BNPL Repayment Allocations Table
CREATE TABLE IF NOT EXISTS bnpl_repayment_allocations (
    id UUID PRIMARY KEY,
    repayment_id UUID NOT NULL REFERENCES bnpl_repayments(id) ON DELETE CASCADE,
    debt_id UUID NOT NULL REFERENCES bnpl_debts(id),
    order_no INT NOT NULL DEFAULT 1,
    principal_paid BIGINT NOT NULL DEFAULT 0,
    fee_paid BIGINT NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_bnpl_alloc_repayment ON bnpl_repayment_allocations(repayment_id);

-- 7. Seed Transaction Type Config
INSERT INTO txn_type_config (type, counts_as_expense_for_initiator, counts_as_income_for_counterparty, created_at)
VALUES 
    ('BNPL_PAYMENT', TRUE, FALSE, CURRENT_TIMESTAMP),
    ('BNPL_REPAYMENT', FALSE, FALSE, CURRENT_TIMESTAMP);
