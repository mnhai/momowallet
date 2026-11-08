package com.wallet;

import com.wallet.modules.config.service.AppConfigService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@ActiveProfiles("test")
public class AppConfigServiceTest {

    @Autowired
    private AppConfigService appConfigService;

    @Test
    @DisplayName("Verify reading seeded app configs (BR-10, BR-17, BR-28)")
    public void testReadSeededConfigs() {
        // BR-10: 20M per txn
        long transferLimitPerTxn = appConfigService.getLong("txn.transfer.limit.per_txn", 0L);
        assertEquals(20_000_000L, transferLimitPerTxn);

        // BR-10: 50M daily
        long transferLimitDaily = appConfigService.getLong("txn.transfer.limit.daily", 0L);
        assertEquals(50_000_000L, transferLimitDaily);

        // BR-28: min 50k for BNPL
        long bnplMinRepayment = appConfigService.getLong("bnpl.repayment.min_amount", 0L);
        assertEquals(50_000L, bnplMinRepayment);

        // Fallback for non-existent key
        long fallback = appConfigService.getLong("non.existent.key", 999L);
        assertEquals(999L, fallback);

        // All active configs
        Map<String, Object> allConfigs = appConfigService.getAllActiveConfigs();
        assertFalse(allConfigs.isEmpty());
        assertTrue(allConfigs.containsKey("txn.transfer.limit.per_txn"));
    }
}

