-- V8: Savings & Tai Loc Wallet Schema (SAV-01..04, BR-16, BR-17, BR-18)

-- 1. Modify accounts unique index to allow multiple TERM_DEPOSIT accounts per user
DROP INDEX IF EXISTS idx_accounts_main_wallet;
-- PostgreSQL native: CREATE UNIQUE INDEX idx_accounts_user_unique_type ON accounts(owner_user_id, type) WHERE type IN ('MAIN_WALLET', 'TAILOC_SAVINGS');
CREATE INDEX idx_accounts_user_unique_type ON accounts(owner_user_id, type);

-- 2. System interest expense account
INSERT INTO accounts (id, owner_user_id, type, balance, held_balance, currency, status, allow_negative, created_at, updated_at)
VALUES ('00000000-0000-0000-0000-000000000003', NULL, 'SYS_INTEREST_EXPENSE', 0, 0, 'VND', 'ACTIVE', TRUE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- 3. Term Products Table
CREATE TABLE IF NOT EXISTS term_products (
    id UUID PRIMARY KEY,
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    term_days INT NOT NULL,
    annual_rate NUMERIC(7,5) NOT NULL,
    early_withdraw_rate NUMERIC(7,5) NOT NULL DEFAULT 0.00100,
    min_amount BIGINT NOT NULL DEFAULT 100000,
    max_amount BIGINT NOT NULL DEFAULT 500000000,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    sort_order INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- Seed 4 Term Products
INSERT INTO term_products (id, code, name, term_days, annual_rate, early_withdraw_rate, min_amount, max_amount, is_active, sort_order)
VALUES 
    ('10000000-0000-0000-0000-000000000001', 'TERM_1M', 'Tiết kiệm 1 tháng', 30, 0.03500, 0.00100, 100000, 500000000, TRUE, 1),
    ('10000000-0000-0000-0000-000000000002', 'TERM_3M', 'Tiết kiệm 3 tháng', 90, 0.04000, 0.00100, 100000, 500000000, TRUE, 2),
    ('10000000-0000-0000-0000-000000000003', 'TERM_6M', 'Tiết kiệm 6 tháng', 180, 0.05000, 0.00100, 100000, 500000000, TRUE, 3),
    ('10000000-0000-0000-0000-000000000004', 'TERM_12M', 'Tiết kiệm 12 tháng', 365, 0.06000, 0.00100, 100000, 500000000, TRUE, 4);

-- 4. Term Deposits Table
CREATE TABLE IF NOT EXISTS term_deposits (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
    product_code VARCHAR(50) NOT NULL,
    term_days INT NOT NULL,
    annual_rate NUMERIC(7,5) NOT NULL,
    early_withdraw_rate NUMERIC(7,5) NOT NULL,
    principal_initial BIGINT NOT NULL,
    principal_remaining BIGINT NOT NULL,
    interest_paid_total BIGINT NOT NULL DEFAULT 0,
    opened_at TIMESTAMP WITH TIME ZONE NOT NULL,
    maturity_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    open_transaction_id UUID REFERENCES transactions(id),
    closed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_term_deposits_user_id ON term_deposits(user_id);
CREATE INDEX IF NOT EXISTS idx_term_deposits_account_id ON term_deposits(account_id);
CREATE INDEX IF NOT EXISTS idx_term_deposits_status ON term_deposits(status);

-- 5. Tai Loc Accounts Table
CREATE TABLE IF NOT EXISTS tailoc_accounts (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE RESTRICT,
    account_id UUID NOT NULL UNIQUE REFERENCES accounts(id) ON DELETE RESTRICT,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_tailoc_accounts_user_id ON tailoc_accounts(user_id);

-- 6. Tai Loc Interest Daily Table
CREATE TABLE IF NOT EXISTS tailoc_interest_daily (
    id BIGSERIAL PRIMARY KEY,
    tailoc_account_id UUID NOT NULL REFERENCES tailoc_accounts(id) ON DELETE CASCADE,
    accrual_date DATE NOT NULL,
    eligible_balance BIGINT NOT NULL,
    annual_rate NUMERIC(7,5) NOT NULL,
    interest NUMERIC(20,6) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ACCRUED',
    credited_month VARCHAR(7),
    credit_transaction_id UUID REFERENCES transactions(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT uq_tailoc_daily_accrual UNIQUE (tailoc_account_id, accrual_date)
);

CREATE INDEX IF NOT EXISTS idx_tailoc_interest_account_status ON tailoc_interest_daily(tailoc_account_id, status);
CREATE INDEX IF NOT EXISTS idx_tailoc_interest_accrual_date ON tailoc_interest_daily(accrual_date);

-- 7. App configs
INSERT INTO app_configs (config_key, config_value, data_type, description, effective_from, effective_to)
VALUES ('savings.min_deposit', '100000', 'NUMBER', 'Số tiền gửi tiết kiệm tối thiểu (VND)', CURRENT_TIMESTAMP, NULL);

-- 8. Txn Type Config
INSERT INTO txn_type_config (type, counts_as_expense_for_initiator, counts_as_income_for_counterparty, created_at)
VALUES 
    ('TERM_DEPOSIT_OPEN', FALSE, FALSE, CURRENT_TIMESTAMP),
    ('TERM_DEPOSIT_SETTLE', FALSE, FALSE, CURRENT_TIMESTAMP),
    ('TAILOC_DEPOSIT', FALSE, FALSE, CURRENT_TIMESTAMP),
    ('TAILOC_WITHDRAW', FALSE, FALSE, CURRENT_TIMESTAMP),
    ('TAILOC_INTEREST', FALSE, FALSE, CURRENT_TIMESTAMP);
