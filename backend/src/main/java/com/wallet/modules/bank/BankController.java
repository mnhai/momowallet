package com.wallet.modules.bank;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.bank.dto.*;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
public class BankController {

    private final BankService bankService;

    public BankController(BankService bankService) {
        this.bankService = bankService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @GetMapping("/banks")
    public ResponseEntity<ApiResponse<List<BankResponse>>> getBanks() {
        return ResponseEntity.ok(ApiResponse.ok(bankService.getSupportedBanks()));
    }

    @GetMapping("/bank-links")
    public ResponseEntity<ApiResponse<List<BankLinkResponse>>> getBankLinks() {
        UUID userId = getCurrentUserId();
        return ResponseEntity.ok(ApiResponse.ok(bankService.getUserBankLinks(userId)));
    }

    @PostMapping("/bank-links/verify")
    public ResponseEntity<ApiResponse<VerifyBankLinkResponse>> verifyBankLink(
            @Valid @RequestBody VerifyBankLinkRequest req) {
        UUID userId = getCurrentUserId();
        return ResponseEntity.ok(ApiResponse.ok(bankService.verifyBankLink(userId, req)));
    }

    @PostMapping("/bank-links")
    public ResponseEntity<ApiResponse<BankLinkResponse>> linkBank(
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken,
            @Valid @RequestBody LinkBankRequest req) {
        UUID userId = getCurrentUserId();
        return ResponseEntity.ok(ApiResponse.ok(bankService.linkBank(userId, authToken, req)));
    }

    @PostMapping("/bank-links/{id}/unlink/check")
    public ResponseEntity<ApiResponse<UnlinkCheckResponse>> checkCanUnlink(
            @PathVariable("id") UUID bankLinkId) {
        UUID userId = getCurrentUserId();
        return ResponseEntity.ok(ApiResponse.ok(bankService.checkCanUnlink(userId, bankLinkId)));
    }

    @PostMapping("/bank-links/{id}/unlink")
    public ResponseEntity<ApiResponse<BankLinkResponse>> unlinkBank(
            @PathVariable("id") UUID bankLinkId,
            @RequestHeader(value = "X-Auth-Token", required = false) String authToken) {
        UUID userId = getCurrentUserId();
        return ResponseEntity.ok(ApiResponse.ok(bankService.unlinkBank(userId, bankLinkId, authToken)));
    }
}
