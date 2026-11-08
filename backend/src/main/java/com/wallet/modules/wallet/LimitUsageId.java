package com.wallet.modules.wallet;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import lombok.*;

import java.io.Serializable;
import java.util.Objects;
import java.util.UUID;

@Embeddable
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class LimitUsageId implements Serializable {

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Enumerated(EnumType.STRING)
    @Column(name = "period_type", nullable = false, length = 10)
    private PeriodType periodType;

    @Column(name = "period_key", nullable = false, length = 20)
    private String periodKey;

    @Column(name = "txn_type", nullable = false, length = 30)
    private String txnType;

    @Override
    public boolean equals(Object o) {
        if (this == o) return true;
        if (o == null || getClass() != o.getClass()) return false;
        LimitUsageId that = (LimitUsageId) o;
        return Objects.equals(userId, that.userId) &&
                periodType == that.periodType &&
                Objects.equals(periodKey, that.periodKey) &&
                Objects.equals(txnType, that.txnType);
    }

    @Override
    public int hashCode() {
        return Objects.hash(userId, periodType, periodKey, txnType);
    }
}
