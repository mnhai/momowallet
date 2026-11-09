package com.wallet.modules.notification;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.notification.dto.NotificationPageResponse;
import com.wallet.modules.notification.dto.NotificationResponse;
import com.wallet.modules.notification.dto.UnreadCountResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.Map;
import java.util.UUID;

@Service
public class NotificationService {

    private static final Logger log = LoggerFactory.getLogger(NotificationService.class);
    private final NotificationRepository notificationRepository;

    public NotificationService(NotificationRepository notificationRepository) {
        this.notificationRepository = notificationRepository;
    }

    @Transactional
    public NotificationResponse createNotification(UUID userId, String title, String body, NotificationType type, Map<String, Object> data, String dedupeKey) {
        if (dedupeKey != null && !dedupeKey.isBlank()) {
            if (notificationRepository.existsByDedupeKey(dedupeKey)) {
                log.info("Notification with dedupeKey {} already exists, skipping creation", dedupeKey);
                return notificationRepository.findByDedupeKey(dedupeKey)
                        .map(NotificationResponse::from)
                        .orElse(null);
            }
        }

        Notification notification = Notification.builder()
                .userId(userId)
                .title(title)
                .body(body)
                .type(type)
                .data(data)
                .dedupeKey(dedupeKey)
                .isRead(false)
                .build();

        Notification saved = notificationRepository.save(notification);
        return NotificationResponse.from(saved);
    }

    @Transactional(readOnly = true)
    public NotificationPageResponse getNotifications(UUID userId, int page, int size, boolean unreadOnly) {
        Pageable pageable = PageRequest.of(Math.max(0, page), Math.max(1, size));
        Page<Notification> result = unreadOnly
                ? notificationRepository.findByUserIdAndIsReadFalseOrderByCreatedAtDesc(userId, pageable)
                : notificationRepository.findByUserIdOrderByCreatedAtDesc(userId, pageable);

        long unreadCount = notificationRepository.countByUserIdAndIsReadFalse(userId);

        return NotificationPageResponse.builder()
                .items(result.getContent().stream().map(NotificationResponse::from).toList())
                .totalElements(result.getTotalElements())
                .totalPages(result.getTotalPages())
                .page(result.getNumber())
                .size(result.getSize())
                .unreadCount(unreadCount)
                .build();
    }

    @Transactional(readOnly = true)
    public UnreadCountResponse getUnreadCount(UUID userId) {
        long count = notificationRepository.countByUserIdAndIsReadFalse(userId);
        return new UnreadCountResponse(count);
    }

    @Transactional
    public NotificationResponse markAsRead(UUID userId, UUID notificationId) {
        Notification notification = notificationRepository.findByUserIdAndId(userId, notificationId)
                .orElseThrow(() -> new AppException(ErrorCode.NOTIFICATION_NOT_FOUND));

        if (!notification.isRead()) {
            notification.setRead(true);
            notification.setReadAt(OffsetDateTime.now());
            notification = notificationRepository.save(notification);
        }

        return NotificationResponse.from(notification);
    }

    @Transactional
    public int markAllAsRead(UUID userId) {
        return notificationRepository.markAllAsReadByUserId(userId, OffsetDateTime.now());
    }
}
