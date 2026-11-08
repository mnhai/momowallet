package com.wallet;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.common.idempotency.IdempotencyRecord;
import com.wallet.common.idempotency.IdempotencyService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@ActiveProfiles("test")
public class IdempotencyServiceTest {

    @Autowired
    private IdempotencyService idempotencyService;

    @Test
    @DisplayName("QT-GD-01.5: Idempotency claim fresh key then complete and return cached result")
    public void testIdempotencyFlow() {
        String key = UUID.randomUUID().toString();
        UUID userId = UUID.randomUUID();
        String payload = "{\"amount\": 500000, \"receiver\": \"0987654321\"}";
        String hash = IdempotencyService.computeHash(payload);

        // 1. Fresh claim should return empty (meaning caller proceeds)
        Optional<IdempotencyRecord> firstClaim = idempotencyService.claim(key, userId, hash, 3600);
        assertTrue(firstClaim.isEmpty(), "First claim should not find completed record");

        // 2. While in progress, duplicate request should throw IDEMPOTENCY_IN_PROGRESS
        AppException inProgressEx = assertThrows(AppException.class, () -> {
            idempotencyService.claim(key, userId, hash, 3600);
        });
        assertEquals(ErrorCode.IDEMPOTENCY_IN_PROGRESS, inProgressEx.getErrorCode());

        // 3. Mark completed
        String responseBody = "{\"success\":true,\"data\":{\"txnId\":\"TXN123\"}}";
        idempotencyService.complete(key, userId, 200, responseBody);

        // 4. Repeated request with identical key and hash should return cached response
        Optional<IdempotencyRecord> secondClaim = idempotencyService.claim(key, userId, hash, 3600);
        assertTrue(secondClaim.isPresent(), "Second claim should find completed record");
        assertEquals(200, secondClaim.get().getResponseCode());
        assertEquals(responseBody, secondClaim.get().getResponseBody());

        // 5. Repeated request with same key but DIFFERENT hash should throw IDEMPOTENCY_CONFLICT
        String differentPayload = "{\"amount\": 1000000, \"receiver\": \"0987654321\"}";
        String diffHash = IdempotencyService.computeHash(differentPayload);

        AppException conflictEx = assertThrows(AppException.class, () -> {
            idempotencyService.claim(key, userId, diffHash, 3600);
        });
        assertEquals(ErrorCode.IDEMPOTENCY_CONFLICT, conflictEx.getErrorCode());
    }
}

