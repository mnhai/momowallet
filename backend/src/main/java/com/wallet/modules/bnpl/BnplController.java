package com.wallet.modules.bnpl;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.bnpl.dto.*;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/bnpl")
public class BnplController {

    private final BnplService bnplService;

    public BnplController(BnplService bnplService) {
        this.bnplService = bnplService;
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

    @PostMapping({"/register", "/profile/register"})
    public ResponseEntity<ApiResponse<BnplProfileResponse>> register(
            @RequestBody(required = false) BnplRegisterRequest request) {
        UUID userId = getCurrentUserId();
        BnplProfileResponse response = bnplService.register(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping("/profile")
    public ResponseEntity<ApiResponse<BnplProfileResponse>> getProfile() {
        UUID userId = getCurrentUserId();
        BnplProfileResponse response = bnplService.getProfile(userId);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping("/services")
    public ResponseEntity<ApiResponse<List<PaymentServiceResponse>>> getServices() {
        List<PaymentServiceResponse> list = bnplService.getServices();
        return ResponseEntity.ok(ApiResponse.ok(list));
    }

    @PostMapping("/pay")
    public ResponseEntity<ApiResponse<BnplDebtResponse>> payService(
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody BnplPayServiceRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = resolveIdempotencyKey(idempotencyKeyHeader, xIdempotencyKeyHeader);
        BnplDebtResponse response = bnplService.payService(userId, request, authToken, idempotencyKey);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping("/debts")
    public ResponseEntity<ApiResponse<List<BnplDebtResponse>>> getDebts() {
        UUID userId = getCurrentUserId();
        List<BnplDebtResponse> list = bnplService.getDebts(userId);
        return ResponseEntity.ok(ApiResponse.ok(list));
    }

    @PostMapping("/repayments/quote")
    public ResponseEntity<ApiResponse<BnplQuoteResponse>> createQuote(
            @Valid @RequestBody BnplQuoteRequest request) {
        UUID userId = getCurrentUserId();
        BnplQuoteResponse response = bnplService.createRepaymentQuote(userId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/repayments")
    public ResponseEntity<ApiResponse<BnplRepaymentResponse>> executeRepayment(
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody BnplRepaymentRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = resolveIdempotencyKey(idempotencyKeyHeader, xIdempotencyKeyHeader);
        BnplRepaymentResponse response = bnplService.executeRepayment(userId, request, authToken, idempotencyKey);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
