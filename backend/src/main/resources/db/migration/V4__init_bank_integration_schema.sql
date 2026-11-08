-- V4: Bank Integration & Link Management Schema (ACC-07, ACC-08)

CREATE TABLE IF NOT EXISTS banks (
    id UUID PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    logo_url VARCHAR(255),
    is_supported BOOLEAN NOT NULL DEFAULT TRUE,
    sort_order INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_banks_supported_sort ON banks(is_supported, sort_order ASC, name ASC);

-- Seed 5 initial banks
INSERT INTO banks (id, code, name, logo_url, is_supported, sort_order, created_at)
VALUES 
    ('10000000-0000-0000-0000-000000000001', 'VCB', 'Vietcombank', 'https://assets.wallet.com/banks/vcb.png', TRUE, 1, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000002', 'TCB', 'Techcombank', 'https://assets.wallet.com/banks/tcb.png', TRUE, 2, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000003', 'MB', 'MBBank', 'https://assets.wallet.com/banks/mb.png', TRUE, 3, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000004', 'VTB', 'VietinBank', 'https://assets.wallet.com/banks/vtb.png', TRUE, 4, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000005', 'ACB', 'ACB', 'https://assets.wallet.com/banks/acb.png', TRUE, 5, CURRENT_TIMESTAMP);

CREATE TABLE IF NOT EXISTS bank_links (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    bank_id UUID NOT NULL REFERENCES banks(id) ON DELETE RESTRICT,
    account_number_hash VARCHAR(64) NOT NULL,
    account_number_masked VARCHAR(30) NOT NULL,
    account_holder_name VARCHAR(100) NOT NULL,
    bank_ref VARCHAR(100),
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    linked_at TIMESTAMP WITH TIME ZONE,
    unlinked_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- Partial Unique Index chống trùng liên kết đang hoạt động (BR-06):
-- PostgreSQL native: CREATE UNIQUE INDEX idx_unique_active_bank_link ON bank_links (user_id, bank_id, account_number_hash) WHERE status IN ('ACTIVE', 'UNLINKING');
CREATE UNIQUE INDEX idx_unique_active_bank_link ON bank_links (user_id, bank_id, account_number_hash);
CREATE INDEX idx_bank_links_user_id ON bank_links(user_id);

CREATE TABLE IF NOT EXISTS bank_link_verifications (
    verification_id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    bank_id UUID NOT NULL REFERENCES banks(id) ON DELETE RESTRICT,
    account_number_hash VARCHAR(64) NOT NULL,
    account_number_masked VARCHAR(30) NOT NULL,
    account_holder_name VARCHAR(100) NOT NULL,
    challenge_id UUID REFERENCES auth_challenges(id) ON DELETE SET NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE INDEX idx_bank_verifications_user_status ON bank_link_verifications(user_id, status);

-- Cập nhật bảng transactions (Module 4 Integration)
ALTER TABLE transactions ADD COLUMN IF NOT EXISTS bank_link_id UUID REFERENCES bank_links(id);
CREATE INDEX IF NOT EXISTS idx_transactions_bank_link_status ON transactions(bank_link_id, status);
