package com.wallet.modules.expense;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.expense.dto.SpendingLimitPreviewRequest;
import com.wallet.modules.expense.dto.SpendingLimitPreviewResponse;
import com.wallet.modules.expense.dto.SpendingLimitRequest;
import com.wallet.modules.expense.dto.SpendingLimitResponse;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/expense/limits")
public class SpendingLimitController {

    private final SpendingLimitService spendingLimitService;

    public SpendingLimitController(SpendingLimitService spendingLimitService) {
        this.spendingLimitService = spendingLimitService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @PostMapping("/preview")
    public ResponseEntity<ApiResponse<SpendingLimitPreviewResponse>> previewLimit(
            @RequestBody @Valid SpendingLimitPreviewRequest request) {
        UUID userId = getCurrentUserId();
        SpendingLimitPreviewResponse response = spendingLimitService.previewLimit(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<SpendingLimitResponse>> createLimit(
            @RequestBody @Valid SpendingLimitRequest request) {
        UUID userId = getCurrentUserId();
        SpendingLimitResponse response = spendingLimitService.createLimit(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<SpendingLimitResponse>>> getLimits() {
        UUID userId = getCurrentUserId();
        List<SpendingLimitResponse> responses = spendingLimitService.getUserLimits(userId);
        return ResponseEntity.ok(ApiResponse.ok(responses));
    }

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<SpendingLimitResponse>> getLimit(@PathVariable("id") UUID id) {
        UUID userId = getCurrentUserId();
        SpendingLimitResponse response = spendingLimitService.getLimitById(userId, id);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PutMapping("/{id}")
    public ResponseEntity<ApiResponse<SpendingLimitResponse>> updateLimit(
            @PathVariable("id") UUID id,
            @RequestBody @Valid SpendingLimitRequest request) {
        UUID userId = getCurrentUserId();
        SpendingLimitResponse response = spendingLimitService.updateLimit(userId, id, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<Void>> deleteLimit(@PathVariable("id") UUID id) {
        UUID userId = getCurrentUserId();
        spendingLimitService.deleteLimit(userId, id);
        return ResponseEntity.ok(ApiResponse.ok(null));
    }
}
