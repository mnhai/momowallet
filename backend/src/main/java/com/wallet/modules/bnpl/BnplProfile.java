package com.wallet.modules.bnpl;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.OffsetDateTime;
import java.util.UUID;

@Entity
@Table(name = "bnpl_profiles")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class BnplProfile {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "user_id", nullable = false, unique = true)
    private UUID userId;

    @Column(name = "credit_limit", nullable = false)
    @Builder.Default
    private Long creditLimit = 2000000L;

    @Column(name = "available_limit", nullable = false)
    @Builder.Default
    private Long availableLimit = 2000000L;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 32)
    @Builder.Default
    private BnplProfileStatus status = BnplProfileStatus.ACTIVE;

    @Column(name = "billing_day", nullable = false)
    @Builder.Default
    private Integer billingDay = 1;

    @Column(name = "due_day", nullable = false)
    @Builder.Default
    private Integer dueDay = 10;

    @Column(name = "terms_version", length = 32)
    @Builder.Default
    private String termsVersion = "1.0";

    @Column(name = "terms_accepted_at")
    @Builder.Default
    private OffsetDateTime termsAcceptedAt = OffsetDateTime.now();

    @Column(name = "restricted_since")
    private OffsetDateTime restrictedSince;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;
}
