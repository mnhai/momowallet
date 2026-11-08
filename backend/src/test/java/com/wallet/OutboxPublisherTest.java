package com.wallet;

import com.wallet.common.outbox.OutboxEvent;
import com.wallet.common.outbox.OutboxEventRepository;
import com.wallet.common.outbox.OutboxPublisher;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.data.domain.PageRequest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@ActiveProfiles("test")
public class OutboxPublisherTest {

    @Autowired
    private OutboxPublisher outboxPublisher;

    @Autowired
    private OutboxEventRepository outboxEventRepository;

    @Test
    @Transactional
    @DisplayName("Verify transactional outbox event creation with PENDING status")
    public void testPublishOutboxEvent() {
        String aggregateId = "USER_12345";
        Map<String, String> payload = Map.of("phone", "0901234567", "status", "ACTIVE");

        OutboxEvent event = outboxPublisher.publish("USER_REGISTERED", "USER", aggregateId, payload);

        assertNotNull(event.getId());
        assertEquals("USER_REGISTERED", event.getEventType());
        assertEquals("USER", event.getAggregateType());
        assertEquals(aggregateId, event.getAggregateId());
        assertEquals(OutboxEvent.Status.PENDING, event.getStatus());
        assertEquals(0, event.getRetryCount());
        assertNotNull(event.getCreatedAt());
        assertTrue(event.getPayload().contains("0901234567"));

        List<OutboxEvent> pending = outboxEventRepository.findByStatusOrderByCreatedAtAsc(
                OutboxEvent.Status.PENDING, PageRequest.of(0, 10));
        assertFalse(pending.isEmpty());
    }
}

