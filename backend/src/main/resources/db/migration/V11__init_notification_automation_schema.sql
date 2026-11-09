-- V11: Notification, Automation & Reconciliation Schema (SYS-03, SYS-04, BR-33..BR-36)

CREATE TABLE IF NOT EXISTS notifications (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    type VARCHAR(64) NOT NULL,
    data JSONB NULL,
    dedupe_key VARCHAR(128) UNIQUE,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    read_at TIMESTAMP WITH TIME ZONE NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_unread ON notifications(user_id, is_read);
CREATE INDEX IF NOT EXISTS idx_notifications_user_created ON notifications(user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS reconciliation_runs (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    run_date DATE NOT NULL,
    status VARCHAR(32) NOT NULL CHECK (status IN ('SUCCESS', 'DISCREPANCY', 'FAILED')),
    total_accounts_checked INT NOT NULL DEFAULT 0,
    total_balance BIGINT NOT NULL DEFAULT 0,
    total_held_balance BIGINT NOT NULL DEFAULT 0,
    delta_sum BIGINT NOT NULL DEFAULT 0,
    issues_count INT NOT NULL DEFAULT 0,
    error_message TEXT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_reconciliation_runs_date ON reconciliation_runs(run_date DESC);

CREATE TABLE IF NOT EXISTS reconciliation_issues (
    id BIGSERIAL PRIMARY KEY,
    run_id UUID NOT NULL REFERENCES reconciliation_runs(id) ON DELETE CASCADE,
    account_id UUID REFERENCES accounts(id) ON DELETE SET NULL,
    issue_type VARCHAR(64) NOT NULL CHECK (issue_type IN ('LEDGER_IMBALANCE', 'BALANCE_MISMATCH', 'NEGATIVE_BALANCE', 'TRANSACTION_NON_ZERO')),
    expected_value BIGINT NULL,
    actual_value BIGINT NULL,
    details TEXT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_reconciliation_issues_run ON reconciliation_issues(run_id);
