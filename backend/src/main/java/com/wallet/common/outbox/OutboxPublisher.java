package com.wallet.common.outbox;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.UUID;

@Service
public class OutboxPublisher {

    private static final Logger log = LoggerFactory.getLogger(OutboxPublisher.class);
    private final OutboxEventRepository repository;
    private final ObjectMapper objectMapper;

    public OutboxPublisher(OutboxEventRepository repository, ObjectMapper objectMapper) {
        this.repository = repository;
        this.objectMapper = objectMapper;
    }

    @Transactional(propagation = Propagation.MANDATORY)
    public <T> OutboxEvent publish(String eventType, String aggregateType, String aggregateId, T payload) {
        try {
            String payloadJson = objectMapper.writeValueAsString(payload);
            OutboxEvent event = OutboxEvent.builder()
                    .eventType(eventType)
                    .aggregateType(aggregateType)
                    .aggregateId(aggregateId)
                    .payload(payloadJson)
                    .status(OutboxEvent.Status.PENDING)
                    .createdAt(OffsetDateTime.now())
                    .build();
            return repository.save(event);
        } catch (JsonProcessingException e) {
            log.error("Failed to serialize outbox event payload for type {}", eventType, e);
            throw new RuntimeException("Could not serialize outbox payload", e);
        }
    }

    @Transactional(propagation = Propagation.MANDATORY)
    public OutboxEvent publish(String eventType, String aggregateType, String aggregateId, String rawPayload) {
        OutboxEvent event = OutboxEvent.builder()
                .eventType(eventType)
                .aggregateType(aggregateType)
                .aggregateId(aggregateId)
                .payload(rawPayload)
                .status(OutboxEvent.Status.PENDING)
                .createdAt(OffsetDateTime.now())
                .build();
        return repository.save(event);
    }
}

