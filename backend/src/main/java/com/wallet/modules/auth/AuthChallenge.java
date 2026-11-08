package com.wallet.modules.auth;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "auth_challenges")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AuthChallenge {

    @Id
    private UUID id;

    @Column(name = "user_id")
    private UUID userId;

    @Column(name = "subject_type", nullable = false, length = 50)
    private String subjectType;

    @Column(name = "subject_id", nullable = false, length = 100)
    private String subjectId;

    @Column(nullable = false, length = 40)
    private String purpose;

    @Column(name = "binding_hash", nullable = false, columnDefinition = "CHAR(64)")
    private String bindingHash;

    @Column(name = "allowed_methods", nullable = false, columnDefinition = "TEXT")
    private String allowedMethods;

    @Column(nullable = false, length = 20)
    @Builder.Default
    private String status = "CREATED";

    @Column(nullable = false)
    @Builder.Default
    private int attempts = 0;

    @Column(name = "max_attempts", nullable = false)
    @Builder.Default
    private int maxAttempts = 5;

    @Column(name = "verified_method", length = 20)
    private String verifiedMethod;

    @Column(name = "verified_at")
    private OffsetDateTime verifiedAt;

    @Column(name = "auth_token_hash", columnDefinition = "CHAR(64)")
    private String authTokenHash;

    @Column(name = "auth_token_expires_at")
    private OffsetDateTime authTokenExpiresAt;

    @Column(name = "expires_at", nullable = false)
    private OffsetDateTime expiresAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;
}
