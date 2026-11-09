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
@RequestMapping("/savings/term-deposits")
public class TermDepositController {

    private final TermDepositService termDepositService;

    public TermDepositController(TermDepositService termDepositService) {
        this.termDepositService = termDepositService;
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

    @PostMapping("/preview")
    public ResponseEntity<ApiResponse<TermDepositPreviewResponse>> preview(
            @Valid @RequestBody TermDepositPreviewRequest request) {
        UUID userId = getCurrentUserId();
        TermDepositPreviewResponse response = termDepositService.previewOpen(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<TermDepositResponse>> openTermDeposit(
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody TermDepositOpenRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = resolveIdempotencyKey(idempotencyKeyHeader, xIdempotencyKeyHeader);
        TermDepositResponse response = termDepositService.openTermDeposit(userId, request, authToken, idempotencyKey);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<TermDepositResponse>>> getDeposits() {
        UUID userId = getCurrentUserId();
        List<TermDepositResponse> list = termDepositService.getDeposits(userId);
        return ResponseEntity.ok(ApiResponse.ok(list));
    }

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<TermDepositResponse>> getDepositDetail(@PathVariable("id") UUID id) {
        UUID userId = getCurrentUserId();
        TermDepositResponse response = termDepositService.getDepositDetail(userId, id);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/{id}/settle/preview")
    public ResponseEntity<ApiResponse<TermDepositSettlePreviewResponse>> previewSettle(
            @PathVariable("id") UUID id,
            @RequestBody(required = false) TermDepositSettlePreviewRequest request) {
        UUID userId = getCurrentUserId();
        TermDepositSettlePreviewResponse response = termDepositService.previewSettle(userId, id, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/{id}/settle")
    public ResponseEntity<ApiResponse<TermDepositSettleResponse>> settleTermDeposit(
            @PathVariable("id") UUID id,
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @RequestBody(required = false) TermDepositSettleRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = resolveIdempotencyKey(idempotencyKeyHeader, xIdempotencyKeyHeader);
        TermDepositSettleResponse response = termDepositService.settleTermDeposit(userId, id, request, authToken, idempotencyKey);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
