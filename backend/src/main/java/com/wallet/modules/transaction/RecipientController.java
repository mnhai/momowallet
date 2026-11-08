package com.wallet.modules.transaction;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.transaction.dto.RecipientLookupResponse;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

@RestController
@RequestMapping("/recipients")
public class RecipientController {

    private final TransactionQueryService transactionQueryService;

    public RecipientController(TransactionQueryService transactionQueryService) {
        this.transactionQueryService = transactionQueryService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @GetMapping("/lookup")
    public ResponseEntity<ApiResponse<RecipientLookupResponse>> lookupRecipient(@RequestParam("phone") String phone) {
        UUID userId = getCurrentUserId();
        RecipientLookupResponse response = transactionQueryService.lookupRecipient(userId, phone);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
