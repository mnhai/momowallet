package com.wallet.modules.transaction;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.transaction.dto.TransactionResponse;
import com.wallet.modules.transaction.dto.WithdrawalPreviewRequest;
import com.wallet.modules.transaction.dto.WithdrawalPreviewResponse;
import com.wallet.modules.transaction.dto.WithdrawalRequest;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/withdrawals")
public class WithdrawalController {

    private final WithdrawalService withdrawalService;

    public WithdrawalController(WithdrawalService withdrawalService) {
        this.withdrawalService = withdrawalService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @PostMapping("/preview")
    public ResponseEntity<ApiResponse<WithdrawalPreviewResponse>> preview(
            @Valid @RequestBody WithdrawalPreviewRequest request) {
        UUID userId = getCurrentUserId();
        WithdrawalPreviewResponse response = withdrawalService.preview(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<TransactionResponse>> withdraw(
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody WithdrawalRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = idempotencyKeyHeader != null ? idempotencyKeyHeader : xIdempotencyKeyHeader;
        TransactionResponse response = withdrawalService.withdraw(userId, request, idempotencyKey, authToken);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
