package com.wallet.modules.notification.dto;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.wallet.modules.notification.Notification;
import com.wallet.modules.notification.NotificationType;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.OffsetDateTime;
import java.util.Map;
import java.util.UUID;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class NotificationResponse {
    private UUID id;
    private UUID userId;
    private String title;
    private String body;
    private NotificationType type;
    private Map<String, Object> data;
    private String dedupeKey;
    @JsonProperty("isRead")
    private boolean isRead;
    private OffsetDateTime readAt;
    private OffsetDateTime createdAt;

    public static NotificationResponse from(Notification n) {
        if (n == null) return null;
        return NotificationResponse.builder()
                .id(n.getId())
                .userId(n.getUserId())
                .title(n.getTitle())
                .body(n.getBody())
                .type(n.getType())
                .data(n.getData())
                .dedupeKey(n.getDedupeKey())
                .isRead(n.isRead())
                .readAt(n.getReadAt())
                .createdAt(n.getCreatedAt())
                .build();
    }
}
