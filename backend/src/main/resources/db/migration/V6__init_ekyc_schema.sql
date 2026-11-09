-- V6: eKYC - Electronic Know Your Customer Schema

CREATE TABLE IF NOT EXISTS ekyc_profiles (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    id_card_number VARCHAR(20),
    id_card_number_hash VARCHAR(64),
    full_name VARCHAR(100),
    date_of_birth DATE,
    gender VARCHAR(10),
    address VARCHAR(255),
    front_image_url VARCHAR(255),
    back_image_url VARCHAR(255),
    selfie_image_url VARCHAR(255),
    status VARCHAR(20) NOT NULL DEFAULT 'INITIATED',
    rejection_reason VARCHAR(255),
    verified_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- Partial Unique Index chống trùng số CCCD đã VERIFIED:
-- PostgreSQL native: CREATE UNIQUE INDEX idx_unique_verified_id_card ON ekyc_profiles (id_card_number_hash) WHERE status = 'VERIFIED';
CREATE INDEX idx_unique_verified_id_card ON ekyc_profiles (id_card_number_hash);
CREATE INDEX idx_ekyc_profiles_user_id ON ekyc_profiles (user_id);
CREATE INDEX idx_ekyc_profiles_status ON ekyc_profiles (status);
