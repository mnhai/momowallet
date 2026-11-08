-- V3: Wallet & Core Double-Entry Ledger Engine Schema

CREATE TABLE IF NOT EXISTS accounts (
    id UUID PRIMARY KEY,
    owner_user_id UUID REFERENCES users(id) ON DELETE RESTRICT,
    type VARCHAR(20) NOT NULL,
    balance BIGINT NOT NULL DEFAULT 0,
    held_balance BIGINT NOT NULL DEFAULT 0,
    currency VARCHAR(3) NOT NULL DEFAULT 'VND',
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    allow_negative BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_accounts_balance_valid CHECK (allow_negative = TRUE OR (balance >= 0 AND held_balance >= 0 AND held_balance <= balance))
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_accounts_main_wallet 
    ON accounts(owner_user_id, type);

CREATE INDEX IF NOT EXISTS idx_accounts_owner_user_id ON accounts(owner_user_id);
CREATE INDEX IF NOT EXISTS idx_accounts_type ON accounts(type);

-- Seed system accounts
INSERT INTO accounts (id, owner_user_id, type, balance, held_balance, currency, status, allow_negative, created_at, updated_at)
VALUES 
    ('00000000-0000-0000-0000-000000000001', NULL, 'SYS_CASH', 0, 0, 'VND', 'ACTIVE', TRUE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('00000000-0000-0000-0000-000000000002', NULL, 'SYS_BNPL', 0, 0, 'VND', 'ACTIVE', TRUE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

CREATE TABLE IF NOT EXISTS account_holds (
    id BIGSERIAL PRIMARY KEY,
    account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
    transaction_id UUID NOT NULL UNIQUE,
    amount BIGINT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resolved_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX IF NOT EXISTS idx_account_holds_account_status ON account_holds(account_id, status);

CREATE TABLE IF NOT EXISTS transactions (
    id UUID PRIMARY KEY,
    code VARCHAR(32) NOT NULL UNIQUE,
    type VARCHAR(30) NOT NULL,
    status VARCHAR(20) NOT NULL,
    amount BIGINT NOT NULL,
    fee BIGINT NOT NULL DEFAULT 0,
    initiator_user_id UUID REFERENCES users(id),
    counterparty_user_id UUID REFERENCES users(id),
    idempotency_key VARCHAR(120),
    request_hash VARCHAR(64),
    failure_reason VARCHAR(255),
    pending_since TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_transactions_code ON transactions(code);
CREATE INDEX IF NOT EXISTS idx_transactions_initiator ON transactions(initiator_user_id);
CREATE INDEX IF NOT EXISTS idx_transactions_idempotency ON transactions(idempotency_key);

CREATE TABLE IF NOT EXISTS ledger_entries (
    id BIGSERIAL PRIMARY KEY,
    transaction_id UUID NOT NULL REFERENCES transactions(id) ON DELETE RESTRICT,
    account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
    direction VARCHAR(10) NOT NULL,
    amount BIGINT NOT NULL,
    delta BIGINT NOT NULL,
    post_balance BIGINT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_ledger_entries_transaction_id ON ledger_entries(transaction_id);
CREATE INDEX IF NOT EXISTS idx_ledger_entries_account_created ON ledger_entries(account_id, created_at DESC);

CREATE TABLE IF NOT EXISTS limit_usage (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    period_type VARCHAR(10) NOT NULL,
    period_key VARCHAR(20) NOT NULL,
    txn_type VARCHAR(30) NOT NULL,
    amount_used BIGINT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    PRIMARY KEY (user_id, period_type, period_key, txn_type)
);
