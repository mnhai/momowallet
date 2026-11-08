-- V1: Foundation / Core Infra schema (app_configs, audit_logs, outbox_events, idempotency_records)

CREATE TABLE IF NOT EXISTS app_configs (
    config_key VARCHAR(100) PRIMARY KEY,
    config_value TEXT NOT NULL,
    data_type VARCHAR(20) NOT NULL,
    description VARCHAR(255),
    effective_from TIMESTAMP WITH TIME ZONE,
    effective_to TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE IF NOT EXISTS audit_logs (
    id BIGSERIAL PRIMARY KEY,
    event_type VARCHAR(100) NOT NULL,
    actor_user_id UUID,
    target_id VARCHAR(100),
    ip_address VARCHAR(45),
    details TEXT,
    status VARCHAR(20) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE INDEX idx_audit_logs_actor ON audit_logs(actor_user_id, created_at DESC);
CREATE INDEX idx_audit_logs_event ON audit_logs(event_type, created_at DESC);

CREATE TABLE IF NOT EXISTS outbox_events (
    id UUID PRIMARY KEY,
    event_type VARCHAR(100) NOT NULL,
    aggregate_type VARCHAR(50) NOT NULL,
    aggregate_id VARCHAR(100) NOT NULL,
    payload TEXT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    retry_count INT NOT NULL DEFAULT 0,
    last_error TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    processed_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_outbox_events_status ON outbox_events(status, created_at ASC);

CREATE TABLE IF NOT EXISTS idempotency_records (
    id BIGSERIAL PRIMARY KEY,
    idempotency_key VARCHAR(120) NOT NULL,
    user_id UUID,
    request_hash VARCHAR(64) NOT NULL,
    status VARCHAR(20) NOT NULL,
    response_code INT,
    response_body TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    CONSTRAINT uq_idempotency_key_user UNIQUE (idempotency_key, user_id)
);

CREATE INDEX idx_idempotency_lookup ON idempotency_records(idempotency_key, user_id, expires_at);

-- Initial Business Configurations (SDD 4.3 & BR-10, BR-11, BR-17, BR-18, BR-28, ASM-09)
INSERT INTO app_configs (config_key, config_value, data_type, description, effective_from, effective_to) VALUES
('txn.transfer.limit.per_txn', '20000000', 'NUMBER', 'Hạn mức chuyển tiền tối đa mỗi giao dịch (VND)', CURRENT_TIMESTAMP, NULL),
('txn.transfer.limit.daily', '50000000', 'NUMBER', 'Hạn mức chuyển tiền tối đa mỗi ngày (VND)', CURRENT_TIMESTAMP, NULL),
('txn.transfer.limit.monthly', '200000000', 'NUMBER', 'Hạn mức chuyển tiền tối đa mỗi tháng (VND)', CURRENT_TIMESTAMP, NULL),
('txn.topup.limit.per_txn', '20000000', 'NUMBER', 'Hạn mức nạp tiền tối đa mỗi giao dịch (VND)', CURRENT_TIMESTAMP, NULL),
('txn.topup.limit.daily', '50000000', 'NUMBER', 'Hạn mức nạp tiền tối đa mỗi ngày (VND)', CURRENT_TIMESTAMP, NULL),
('txn.withdraw.limit.per_txn', '20000000', 'NUMBER', 'Hạn mức rút tiền tối đa mỗi giao dịch (VND)', CURRENT_TIMESTAMP, NULL),
('txn.withdraw.limit.daily', '50000000', 'NUMBER', 'Hạn mức rút tiền tối đa mỗi ngày (VND)', CURRENT_TIMESTAMP, NULL),
('savings.tailoc.annual_rate', '0.01000', 'NUMBER', 'Lãi suất Ví Tài Lộc không kỳ hạn (%/năm)', CURRENT_TIMESTAMP, NULL),
('savings.early_withdraw_rate', '0.00100', 'NUMBER', 'Lãi suất rút trước hạn tiết kiệm kỳ hạn (%/năm)', CURRENT_TIMESTAMP, NULL),
('bnpl.repayment.min_amount', '50000', 'NUMBER', 'Số tiền tối thiểu khi trả nợ một phần BNPL (VND)', CURRENT_TIMESTAMP, NULL),
('auth.password.min_length', '8', 'NUMBER', 'Độ dài tối thiểu của mật khẩu', CURRENT_TIMESTAMP, NULL),
('auth.pin.length', '6', 'NUMBER', 'Độ dài mã PIN giao dịch', CURRENT_TIMESTAMP, NULL),
('auth.max_failed_logins', '5', 'NUMBER', 'Số lần đăng nhập sai tối đa trước khi khóa tạm thời', CURRENT_TIMESTAMP, NULL),
('auth.lock_duration_minutes', '15', 'NUMBER', 'Thời gian khóa tài khoản tạm thời (phút)', CURRENT_TIMESTAMP, NULL);

