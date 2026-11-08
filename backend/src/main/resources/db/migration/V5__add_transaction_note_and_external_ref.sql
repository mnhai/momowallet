-- V5: Add Transaction Note and External Ref (Module 5: Transactions Core)

ALTER TABLE transactions ADD COLUMN IF NOT EXISTS note VARCHAR(255);
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS external_ref VARCHAR(100);

CREATE INDEX IF NOT EXISTS idx_transactions_initiator_created ON transactions(initiator_user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_counterparty_created ON transactions(counterparty_user_id, created_at DESC);
