package com.wallet.modules.transaction;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.transaction.dto.TransactionResponse;
import com.wallet.modules.transaction.dto.TransferPreviewRequest;
import com.wallet.modules.transaction.dto.TransferPreviewResponse;
import com.wallet.modules.transaction.dto.TransferRequest;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/transfers")
public class TransferController {

    private final TransferService transferService;

    public TransferController(TransferService transferService) {
        this.transferService = transferService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @PostMapping("/preview")
    public ResponseEntity<ApiResponse<TransferPreviewResponse>> preview(
            @Valid @RequestBody TransferPreviewRequest request) {
        UUID userId = getCurrentUserId();
        TransferPreviewResponse response = transferService.preview(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<TransactionResponse>> transfer(
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody TransferRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = idempotencyKeyHeader != null ? idempotencyKeyHeader : xIdempotencyKeyHeader;
        TransactionResponse response = transferService.transfer(userId, request, idempotencyKey, authToken);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
