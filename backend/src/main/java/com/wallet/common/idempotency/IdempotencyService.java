package com.wallet.common.idempotency;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.OffsetDateTime;
import java.util.HexFormat;
import java.util.Optional;
import java.util.UUID;

@Service
public class IdempotencyService {

    private static final Logger log = LoggerFactory.getLogger(IdempotencyService.class);
    private final IdempotencyRecordRepository repository;

    public IdempotencyService(IdempotencyRecordRepository repository) {
        this.repository = repository;
    }

    public static String computeHash(String payload) {
        if (payload == null) {
            payload = "";
        }
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(payload.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash);
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException("SHA-256 algorithm not available", e);
        }
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public Optional<IdempotencyRecord> claim(String idempotencyKey, UUID userId, String requestHash, int ttlSeconds) {
        if (idempotencyKey == null || idempotencyKey.isBlank()) {
            return Optional.empty();
        }

        Optional<IdempotencyRecord> existingOpt = repository.findByKeyAndUser(idempotencyKey, userId);
        if (existingOpt.isPresent()) {
            IdempotencyRecord existing = existingOpt.get();
            if (existing.getStatus() == IdempotencyRecord.Status.COMPLETED) {
                if (!existing.getRequestHash().equals(requestHash)) {
                    log.warn("Idempotency conflict for key {}: existing hash {} != incoming {}",
                            idempotencyKey, existing.getRequestHash(), requestHash);
                    throw new AppException(ErrorCode.IDEMPOTENCY_CONFLICT);
                }
                // Same key and same payload: return cached result
                return Optional.of(existing);
            }

            if (existing.getStatus() == IdempotencyRecord.Status.IN_PROGRESS) {
                if (existing.getExpiresAt().isAfter(OffsetDateTime.now())) {
                    log.warn("Idempotency request already in progress for key {}", idempotencyKey);
                    throw new AppException(ErrorCode.IDEMPOTENCY_IN_PROGRESS);
                }
                // If in progress but expired, we allow updating
                existing.setRequestHash(requestHash);
                existing.setStatus(IdempotencyRecord.Status.IN_PROGRESS);
                existing.setExpiresAt(OffsetDateTime.now().plusSeconds(ttlSeconds));
                repository.save(existing);
                return Optional.empty();
            }

            // If FAILED previously, allow retrying with current request
            existing.setRequestHash(requestHash);
            existing.setStatus(IdempotencyRecord.Status.IN_PROGRESS);
            existing.setExpiresAt(OffsetDateTime.now().plusSeconds(ttlSeconds));
            repository.save(existing);
            return Optional.empty();
        }

        // Fresh record
        IdempotencyRecord newRecord = IdempotencyRecord.builder()
                .idempotencyKey(idempotencyKey)
                .userId(userId)
                .requestHash(requestHash)
                .status(IdempotencyRecord.Status.IN_PROGRESS)
                .expiresAt(OffsetDateTime.now().plusSeconds(ttlSeconds))
                .build();
        repository.save(newRecord);
        return Optional.empty();
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void complete(String idempotencyKey, UUID userId, int responseCode, String responseBody) {
        if (idempotencyKey == null || idempotencyKey.isBlank()) {
            return;
        }
        repository.findByKeyAndUser(idempotencyKey, userId).ifPresent(record -> {
            record.setStatus(IdempotencyRecord.Status.COMPLETED);
            record.setResponseCode(responseCode);
            record.setResponseBody(responseBody);
            repository.save(record);
        });
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void fail(String idempotencyKey, UUID userId) {
        if (idempotencyKey == null || idempotencyKey.isBlank()) {
            return;
        }
        repository.findByKeyAndUser(idempotencyKey, userId).ifPresent(record -> {
            record.setStatus(IdempotencyRecord.Status.FAILED);
            repository.save(record);
        });
    }
}

