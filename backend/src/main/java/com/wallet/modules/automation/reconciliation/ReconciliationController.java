package com.wallet.modules.automation.reconciliation;

import com.wallet.common.api.ApiResponse;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;

@RestController
@RequestMapping("/reconciliation")
public class ReconciliationController {

    private final LedgerReconciliationService reconciliationService;

    public ReconciliationController(LedgerReconciliationService reconciliationService) {
        this.reconciliationService = reconciliationService;
    }

    @PostMapping("/run")
    public ResponseEntity<ApiResponse<ReconciliationRunResponse>> runReconciliation(
            @RequestParam(name = "date", required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
        ReconciliationRunResponse response = reconciliationService.runReconciliation(date);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping("/latest")
    public ResponseEntity<ApiResponse<ReconciliationRunResponse>> getLatestRun() {
        ReconciliationRunResponse response = reconciliationService.getLatestRun();
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
