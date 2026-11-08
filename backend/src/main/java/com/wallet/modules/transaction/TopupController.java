package com.wallet.modules.transaction;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.transaction.dto.TopupPreviewRequest;
import com.wallet.modules.transaction.dto.TopupPreviewResponse;
import com.wallet.modules.transaction.dto.TopupRequest;
import com.wallet.modules.transaction.dto.TransactionResponse;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/topups")
public class TopupController {

    private final TopupService topupService;

    public TopupController(TopupService topupService) {
        this.topupService = topupService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @PostMapping("/preview")
    public ResponseEntity<ApiResponse<TopupPreviewResponse>> preview(
            @Valid @RequestBody TopupPreviewRequest request) {
        UUID userId = getCurrentUserId();
        TopupPreviewResponse response = topupService.preview(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<TransactionResponse>> topup(
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody TopupRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = idempotencyKeyHeader != null ? idempotencyKeyHeader : xIdempotencyKeyHeader;
        TransactionResponse response = topupService.topup(userId, request, idempotencyKey, authToken);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
