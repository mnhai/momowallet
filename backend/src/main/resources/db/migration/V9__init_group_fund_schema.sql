-- V9: Group Fund Schema (GRP-01..06, BR-21, BR-22, BR-23)

-- 1. Group Funds Table
CREATE TABLE IF NOT EXISTS group_funds (
    id UUID PRIMARY KEY,
    group_code VARCHAR(10) NOT NULL UNIQUE,
    name VARCHAR(60) NOT NULL,
    description VARCHAR(500),
    goal_description VARCHAR(500),
    target_amount BIGINT NULL CHECK (target_amount IS NULL OR target_amount > 0),
    contribution_rule_text VARCHAR(500),
    min_contribution BIGINT NULL CHECK (min_contribution IS NULL OR min_contribution > 0),
    max_withdraw_per_txn BIGINT NULL CHECK (max_withdraw_per_txn IS NULL OR max_withdraw_per_txn > 0),
    leader_user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'DISSOLVED')),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    dissolved_at TIMESTAMP WITH TIME ZONE NULL
);

-- Index on group name and leader
CREATE INDEX IF NOT EXISTS idx_group_funds_name ON group_funds(name);
CREATE INDEX IF NOT EXISTS idx_group_funds_status ON group_funds(status);
CREATE INDEX IF NOT EXISTS idx_group_funds_leader ON group_funds(leader_user_id);

-- 2. Group Members Table
CREATE TABLE IF NOT EXISTS group_members (
    id UUID PRIMARY KEY,
    fund_id UUID NOT NULL REFERENCES group_funds(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    role VARCHAR(20) NOT NULL CHECK (role IN ('LEADER', 'MEMBER')),
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'LEFT', 'REMOVED')),
    joined_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    left_at TIMESTAMP WITH TIME ZONE NULL,
    removed_at TIMESTAMP WITH TIME ZONE NULL,
    removed_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_group_fund_member UNIQUE (fund_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_group_members_fund_status ON group_members(fund_id, status);
CREATE INDEX IF NOT EXISTS idx_group_members_user_status ON group_members(user_id, status);

-- 3. Group Invitations Table
CREATE TABLE IF NOT EXISTS group_invitations (
    id UUID PRIMARY KEY,
    fund_id UUID NOT NULL REFERENCES group_funds(id) ON DELETE CASCADE,
    inviter_user_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    invitee_phone VARCHAR(20) NOT NULL,
    invitee_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'ACCEPTED', 'REJECTED', 'CANCELLED', 'EXPIRED')),
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    responded_at TIMESTAMP WITH TIME ZONE NULL
);

CREATE INDEX IF NOT EXISTS idx_group_invitations_phone_status ON group_invitations(invitee_phone, status);

-- 4. Group Events Table
CREATE TABLE IF NOT EXISTS group_events (
    id BIGSERIAL PRIMARY KEY,
    fund_id UUID NOT NULL REFERENCES group_funds(id) ON DELETE CASCADE,
    event_type VARCHAR(30) NOT NULL CHECK (event_type IN ('CREATED', 'MEMBER_INVITED', 'MEMBER_JOINED', 'MEMBER_DECLINED', 'MEMBER_LEFT', 'MEMBER_REMOVED', 'FUND_TOPUP', 'FUND_WITHDRAW', 'DISSOLVED')),
    actor_user_id UUID NOT NULL REFERENCES users(id),
    target_user_id UUID REFERENCES users(id),
    amount BIGINT NULL,
    transaction_id UUID REFERENCES transactions(id),
    meta TEXT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_group_events_fund_created ON group_events(fund_id, created_at DESC);

-- 5. App configs: group.max_members = 50
INSERT INTO app_configs (config_key, config_value, data_type, description, effective_from, effective_to)
VALUES ('group.max_members', '50', 'NUMBER', 'Số thành viên tối đa trong quỹ nhóm', CURRENT_TIMESTAMP, NULL);

-- 6. Txn Type Config
INSERT INTO txn_type_config (type, counts_as_expense_for_initiator, counts_as_income_for_counterparty, created_at)
VALUES 
    ('FUND_TOPUP', FALSE, FALSE, CURRENT_TIMESTAMP),
    ('FUND_WITHDRAW', FALSE, FALSE, CURRENT_TIMESTAMP);
