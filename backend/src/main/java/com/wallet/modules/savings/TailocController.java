package com.wallet.modules.savings;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.savings.dto.*;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/savings/tailoc")
public class TailocController {

    private final TailocService tailocService;

    public TailocController(TailocService tailocService) {
        this.tailocService = tailocService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    private String resolveIdempotencyKey(String key1, String key2) {
        if (key1 != null && !key1.isBlank()) return key1.trim();
        if (key2 != null && !key2.isBlank()) return key2.trim();
        return null;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<TailocOverviewResponse>> getOverview() {
        UUID userId = getCurrentUserId();
        TailocOverviewResponse response = tailocService.getOverview(userId);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/deposit")
    public ResponseEntity<ApiResponse<TailocOverviewResponse>> deposit(
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody TailocDepositRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = resolveIdempotencyKey(idempotencyKeyHeader, xIdempotencyKeyHeader);
        TailocOverviewResponse response = tailocService.deposit(userId, request, authToken, idempotencyKey);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/withdraw")
    public ResponseEntity<ApiResponse<TailocOverviewResponse>> withdraw(
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody TailocWithdrawRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = resolveIdempotencyKey(idempotencyKeyHeader, xIdempotencyKeyHeader);
        TailocOverviewResponse response = tailocService.withdraw(userId, request, authToken, idempotencyKey);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping("/interest-history")
    public ResponseEntity<ApiResponse<List<TailocInterestRecordResponse>>> getInterestHistory() {
        UUID userId = getCurrentUserId();
        List<TailocInterestRecordResponse> list = tailocService.getInterestHistory(userId);
        return ResponseEntity.ok(ApiResponse.ok(list));
    }
}
