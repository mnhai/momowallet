package com.wallet.common.audit;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.UUID;

@Service
public class AuditService {

    private static final Logger log = LoggerFactory.getLogger(AuditService.class);
    private final AuditLogRepository auditLogRepository;

    public AuditService(AuditLogRepository auditLogRepository) {
        this.auditLogRepository = auditLogRepository;
    }

    @Transactional(propagation = Propagation.REQUIRED)
    public void record(String eventType, String status, UUID actorUserId, String targetId, String details, String ipAddress) {
        try {
            AuditLog auditLog = AuditLog.builder()
                    .eventType(eventType)
                    .status(status)
                    .actorUserId(actorUserId)
                    .targetId(targetId)
                    .details(details)
                    .ipAddress(ipAddress)
                    .createdAt(OffsetDateTime.now())
                    .build();
            auditLogRepository.save(auditLog);
        } catch (Exception e) {
            log.error("Failed to persist audit log for event {}: {}", eventType, e.getMessage());
            // Do not fail the transaction because of secondary audit logging if not configured,
            // or let it bubble up if strict audit is required.
        }
    }

    public void record(String eventType, String status, UUID actorUserId, String targetId, String details) {
        record(eventType, status, actorUserId, targetId, details, null);
    }
}

