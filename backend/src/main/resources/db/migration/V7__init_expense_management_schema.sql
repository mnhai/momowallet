-- V7: Expense Tracking & Budgeting Schema (EXP-01..04)

-- 1. Expense Categories Table (BR-13)
CREATE TABLE IF NOT EXISTS expense_categories (
    id UUID PRIMARY KEY,
    code VARCHAR(50) NOT NULL UNIQUE,
    name_vi VARCHAR(100) NOT NULL,
    name_en VARCHAR(100) NOT NULL,
    icon VARCHAR(50),
    sort_order INT NOT NULL DEFAULT 0,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_expense_categories_active_sort 
    ON expense_categories(is_active, sort_order);

-- Seed 9 predefined expense categories
INSERT INTO expense_categories (id, code, name_vi, name_en, icon, sort_order, is_active, created_at)
VALUES 
    ('10000000-0000-0000-0000-000000000001', 'FOOD', 'Ăn uống', 'Food & Beverage', 'fastfood', 1, TRUE, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000002', 'TRANSPORT', 'Di chuyển', 'Transportation', 'directions_car', 2, TRUE, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000003', 'SHOPPING', 'Mua sắm', 'Shopping', 'shopping_bag', 3, TRUE, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000004', 'BILLS', 'Hóa đơn', 'Bills & Utilities', 'receipt_long', 4, TRUE, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000005', 'ENTERTAINMENT', 'Giải trí', 'Entertainment', 'movie', 5, TRUE, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000006', 'HEALTH', 'Sức khỏe', 'Health & Medical', 'medical_services', 6, TRUE, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000007', 'EDUCATION', 'Giáo dục', 'Education', 'school', 7, TRUE, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000008', 'FAMILY', 'Gia đình', 'Family', 'family_restroom', 8, TRUE, CURRENT_TIMESTAMP),
    ('10000000-0000-0000-0000-000000000009', 'OTHER', 'Khác', 'Other', 'more_horiz', 9, TRUE, CURRENT_TIMESTAMP);

-- 2. Transaction User Metadata (EXP-02)
-- Independent categorization per party (initiator vs counterparty)
CREATE TABLE IF NOT EXISTS txn_user_meta (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    transaction_id UUID NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
    category_id UUID REFERENCES expense_categories(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT uq_txn_user_meta UNIQUE (user_id, transaction_id)
);

CREATE INDEX IF NOT EXISTS idx_txn_user_meta_user_txn 
    ON txn_user_meta(user_id, transaction_id);
CREATE INDEX IF NOT EXISTS idx_txn_user_meta_category 
    ON txn_user_meta(category_id);

-- 3. Transaction Type Config (ASM-05)
CREATE TABLE IF NOT EXISTS txn_type_config (
    type VARCHAR(50) PRIMARY KEY,
    counts_as_expense_for_initiator BOOLEAN NOT NULL DEFAULT FALSE,
    counts_as_income_for_counterparty BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- Seed transaction type rules
INSERT INTO txn_type_config (type, counts_as_expense_for_initiator, counts_as_income_for_counterparty, created_at)
VALUES 
    ('TRANSFER', TRUE, TRUE, CURRENT_TIMESTAMP),
    ('PAYMENT', TRUE, FALSE, CURRENT_TIMESTAMP),
    ('TOPUP', FALSE, FALSE, CURRENT_TIMESTAMP),
    ('WITHDRAW', FALSE, FALSE, CURRENT_TIMESTAMP),
    ('WITHDRAWAL', FALSE, FALSE, CURRENT_TIMESTAMP),
    ('DISBURSEMENT', FALSE, FALSE, CURRENT_TIMESTAMP),
    ('REPAYMENT', FALSE, FALSE, CURRENT_TIMESTAMP);

-- 4. Spending Limits Table (EXP-04, BR-14)
CREATE TABLE IF NOT EXISTS spending_limits (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    amount BIGINT NOT NULL,
    period_type VARCHAR(20) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_spending_limits_dates CHECK (start_date <= end_date),
    CONSTRAINT chk_spending_limits_amount CHECK (amount > 0)
);

CREATE INDEX IF NOT EXISTS idx_spending_limits_user_status 
    ON spending_limits(user_id, status);
CREATE INDEX IF NOT EXISTS idx_spending_limits_dates 
    ON spending_limits(start_date, end_date);

-- 5. Spending Limit Alerts Table (EXP-04, BR-15)
-- UNIQUE(limit_id, threshold) prevents duplicate alerts per threshold per period
CREATE TABLE IF NOT EXISTS spending_limit_alerts (
    id UUID PRIMARY KEY,
    limit_id UUID NOT NULL REFERENCES spending_limits(id) ON DELETE CASCADE,
    threshold INT NOT NULL,
    spent_at_trigger BIGINT NOT NULL,
    triggered_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT uq_limit_threshold UNIQUE (limit_id, threshold)
);

CREATE INDEX IF NOT EXISTS idx_spending_limit_alerts_limit 
    ON spending_limit_alerts(limit_id);

-- 6. Seed App Config for max period days
INSERT INTO app_configs (config_key, config_value, data_type, description, effective_from, effective_to)
VALUES ('expense.limit.max_period_days', '366', 'NUMBER', 'Số ngày tối đa cho một kỳ hạn mức chi tiêu', CURRENT_TIMESTAMP, NULL);
