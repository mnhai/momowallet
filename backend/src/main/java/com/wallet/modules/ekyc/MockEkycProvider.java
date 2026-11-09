package com.wallet.modules.ekyc;

import org.springframework.stereotype.Component;

import java.time.LocalDate;

@Component
public class MockEkycProvider implements EkycProvider {

    @Override
    public EkycVerificationResult verify(String frontUrl, String backUrl, String selfieUrl) {
        String combined = ((frontUrl != null ? frontUrl : "") + " "
                + (backUrl != null ? backUrl : "") + " "
                + (selfieUrl != null ? selfieUrl : "")).toLowerCase();

        if (combined.contains("blur") || combined.contains("invalid")) {
            return new EkycVerificationResult(
                    false,
                    null,
                    null,
                    null,
                    null,
                    null,
                    0.0,
                    "EKYC_IMAGE_QUALITY",
                    "Ảnh mờ hoặc không nhận diện được thông tin"
            );
        }

        if (combined.contains("reject")) {
            return new EkycVerificationResult(
                    false,
                    null,
                    null,
                    null,
                    null,
                    null,
                    0.0,
                    "EKYC_REJECTED",
                    "Giấy tờ không hợp lệ hoặc không khớp khuôn mặt"
            );
        }

        return new EkycVerificationResult(
                true,
                "001200012345",
                "NGUYEN VAN A",
                LocalDate.of(1995, 5, 20),
                "NAM",
                "123 Tran Hung Dao, Quan 1, TP. Ho Chi Minh",
                98.5,
                null,
                null
        );
    }
}
