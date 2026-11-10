-- V12: Seed Complete Demo Mockup Data for Testing & Experience

-- 1. Seed Demo Users
-- Account 1: Phone 0909000001 | Password: Password123@ | PIN: 123456
-- Account 2: Phone 0909000002 | Password: Password123@ | PIN: 123456
-- Password: Password123@ (Hash: $2a$10$Vk7bxOVX0fCk6J0jVb1QQOQcKxGhusPFp1/hTMb1RwmGqGSwqsSQa)
-- PIN: 123456 (Hash: $2a$10$mCrBIqHxQCpvbYZvRrwxZucuHAgEfbiw374ND8ROhNqoP39j9/ELW)
INSERT INTO users (id, phone, email, full_name, password_hash, pin_hash, status, ekyc_status, failed_login_count, created_at, updated_at)
VALUES 
    ('11111111-1111-1111-1111-111111111111', '0909000001', 'nguyenvana@ewallet.vn', 'Nguyễn Văn A', 
     '$2a$10$Vk7bxOVX0fCk6J0jVb1QQOQcKxGhusPFp1/hTMb1RwmGqGSwqsSQa', 
     '$2a$10$mCrBIqHxQCpvbYZvRrwxZucuHAgEfbiw374ND8ROhNqoP39j9/ELW', 
     'ACTIVE', 'VERIFIED', 0, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('22222222-2222-2222-2222-222222222222', '0909000002', 'tranthib@ewallet.vn', 'Trần Thị B', 
     '$2a$10$Vk7bxOVX0fCk6J0jVb1QQOQcKxGhusPFp1/hTMb1RwmGqGSwqsSQa', 
     '$2a$10$mCrBIqHxQCpvbYZvRrwxZucuHAgEfbiw374ND8ROhNqoP39j9/ELW', 
     'ACTIVE', 'VERIFIED', 0, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- 2. Seed Main Wallets
INSERT INTO accounts (id, owner_user_id, type, balance, held_balance, currency, status, allow_negative, created_at, updated_at)
VALUES
    ('a1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'MAIN_WALLET', 50000000, 0, 'VND', 'ACTIVE', FALSE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('a2222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', 'MAIN_WALLET', 20000000, 0, 'VND', 'ACTIVE', FALSE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- 3. Seed Bank Link for User 1 (Vietcombank VCB)
INSERT INTO bank_links (id, user_id, bank_id, account_number_hash, account_number_masked, account_holder_name, status, linked_at, created_at, updated_at)
VALUES
    ('b0000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', '10000000-0000-0000-0000-000000000001',
     'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', '**** **** 1234', 'NGUYEN VAN A', 'ACTIVE', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- 4. Seed eKYC Profile for User 1
INSERT INTO ekyc_profiles (id, user_id, id_card_number, id_card_number_hash, full_name, date_of_birth, address, status, verified_at, created_at, updated_at)
VALUES
    ('e1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '001200012345',
     'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b856', 'NGUYEN VAN A', '1995-05-15', 'Hà Nội, Việt Nam',
     'VERIFIED', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- 5. Seed BNPL Profile & Active Debt
INSERT INTO bnpl_profiles (id, user_id, credit_limit, available_limit, status, billing_day, due_day, terms_version, terms_accepted_at, created_at, updated_at)
VALUES
    ('b1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 5000000, 3500000, 'ACTIVE', 1, 10, '1.0', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

INSERT INTO bnpl_debts (id, profile_id, user_id, original_amount, remaining_amount, fee_amount, fee_paid, service_code, billing_cycle, due_date, status, is_overdue, created_at, updated_at)
VALUES
    ('d1111111-1111-1111-1111-111111111111', 'b1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111',
     1500000, 1500000, 0, 0, 'EVN_ELECTRICITY', '2026-11', '2026-11-20', 'ACTIVE', FALSE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- 6. Seed Group Fund ("Quỹ Du Lịch Hè 2026")
INSERT INTO accounts (id, owner_user_id, type, balance, held_balance, currency, status, allow_negative, created_at, updated_at)
VALUES
    ('a3333333-3333-3333-3333-333333333333', '11111111-1111-1111-1111-111111111111', 'GROUP_FUND', 2000000, 0, 'VND', 'ACTIVE', FALSE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

INSERT INTO group_funds (id, group_code, name, description, target_amount, min_contribution, leader_user_id, account_id, status, created_at, updated_at)
VALUES
    ('f1111111-1111-1111-1111-111111111111', 'GF-DULICH', 'Quỹ Du Lịch Hè 2026', 'Gom tiền đi du lịch Đà Nẵng cùng nhóm bạn thân', 10000000, 100000,
     '11111111-1111-1111-1111-111111111111', 'a3333333-3333-3333-3333-333333333333', 'ACTIVE', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

INSERT INTO group_members (id, fund_id, user_id, role, status, joined_at, created_at, updated_at)
VALUES
    ('f1111111-1111-1111-1111-000000000001', 'f1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'LEADER', 'ACTIVE', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('f1111111-1111-1111-1111-000000000002', 'f1111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222', 'MEMBER', 'ACTIVE', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- 7. Seed Savings (Ví Tài Lộc & Sổ tiết kiệm 6 tháng)
-- 7.1. Ví Tài Lộc (5.000.000 VND)
INSERT INTO accounts (id, owner_user_id, type, balance, held_balance, currency, status, allow_negative, created_at, updated_at)
VALUES
    ('a4444444-4444-4444-4444-444444444444', '11111111-1111-1111-1111-111111111111', 'TAILOC_SAVINGS', 5000000, 0, 'VND', 'ACTIVE', FALSE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

INSERT INTO tailoc_accounts (id, user_id, account_id, status, created_at, updated_at)
VALUES
    ('f2222222-2222-2222-2222-222222222222', '11111111-1111-1111-1111-111111111111', 'a4444444-4444-4444-4444-444444444444', 'ACTIVE', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- 7.2. Sổ tiết kiệm có kỳ hạn 6 tháng (10.000.000 VND)
INSERT INTO accounts (id, owner_user_id, type, balance, held_balance, currency, status, allow_negative, created_at, updated_at)
VALUES
    ('a5555555-5555-5555-5555-555555555555', '11111111-1111-1111-1111-111111111111', 'TERM_DEPOSIT', 10000000, 0, 'VND', 'ACTIVE', FALSE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

INSERT INTO term_deposits (id, user_id, account_id, product_code, term_days, annual_rate, early_withdraw_rate, principal_initial, principal_remaining, interest_paid_total, opened_at, maturity_date, status, created_at, updated_at)
VALUES
    ('f3333333-3333-3333-3333-333333333333', '11111111-1111-1111-1111-111111111111', 'a5555555-5555-5555-5555-555555555555',
     'TERM_6M', 180, 0.05000, 0.00100, 10000000, 10000000, 0, CURRENT_TIMESTAMP, '2027-05-10', 'ACTIVE', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);

-- 8. Seed In-App Notifications for User 1
INSERT INTO notifications (id, user_id, title, body, type, data, dedupe_key, is_read, created_at)
VALUES
    ('f4444444-4444-4444-4444-000000000001', '11111111-1111-1111-1111-111111111111',
     'Chào mừng bạn đến với Ví điện tử E-Wallet!',
     'Tài khoản của bạn đã được khởi tạo và định danh eKYC thành công. Bắt đầu trải nghiệm ngay!',
     'SYSTEM', '{"screen": "home"}', 'WELCOME_1111', FALSE, CURRENT_TIMESTAMP),
    ('f4444444-4444-4444-4444-000000000002', '11111111-1111-1111-1111-111111111111',
     'Biến động số dư: +50.000.000 VND',
     'Ví chính của bạn vừa nhận 50.000.000 VND từ ngân hàng Vietcombank (VCB).',
     'TRANSACTION', '{"screen": "wallet"}', 'TOPUP_INIT_1111', FALSE, CURRENT_TIMESTAMP),
    ('f4444444-4444-4444-4444-000000000003', '11111111-1111-1111-1111-111111111111',
     'Nhắc nợ Ví trả sau EVN',
     'Khoản nợ tiền điện 1.500.000 VND của bạn sẽ đến hạn vào ngày 10 tới. Vui lòng thanh toán đúng hạn.',
     'BNPL_REMINDER_D3', '{"screen": "/bnpl/debts"}', 'BNPL_REMIND_INIT_1111', FALSE, CURRENT_TIMESTAMP);
