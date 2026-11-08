package com.wallet;

import com.wallet.common.audit.AuditLog;
import com.wallet.common.audit.AuditLogRepository;
import com.wallet.common.audit.AuditService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.test.context.ActiveProfiles;

import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@ActiveProfiles("test")
public class AuditServiceTest {

    @Autowired
    private AuditService auditService;

    @Autowired
    private AuditLogRepository auditLogRepository;

    @Test
    @DisplayName("Verify append-only audit logging")
    public void testAuditRecording() {
        UUID actorId = UUID.randomUUID();
        String eventType = "TEST_EVENT";

        auditService.record(eventType, "SUCCESS", actorId, "TARGET_123", "{\"action\": \"test\"}", "127.0.0.1");

        Page<AuditLog> page = auditLogRepository.findByActorUserId(actorId, PageRequest.of(0, 10));
        assertFalse(page.isEmpty());
        AuditLog log = page.getContent().get(0);
        assertEquals(eventType, log.getEventType());
        assertEquals("SUCCESS", log.getStatus());
        assertEquals("TARGET_123", log.getTargetId());
        assertEquals("127.0.0.1", log.getIpAddress());
        assertNotNull(log.getCreatedAt());
    }
}

