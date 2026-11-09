package com.wallet.modules.transaction;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.transaction.dto.TransactionResponse;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.web.PageableDefault;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/transactions")
public class TransactionController {

    private final TransactionQueryService transactionQueryService;

    public TransactionController(TransactionQueryService transactionQueryService) {
        this.transactionQueryService = transactionQueryService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @GetMapping("/{code}")
    public ResponseEntity<ApiResponse<TransactionResponse>> getByCode(@PathVariable("code") String code) {
        UUID userId = getCurrentUserId();
        TransactionResponse response = transactionQueryService.getTransactionByCode(userId, code);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<TransactionResponse>>> getUserTransactions(
            @RequestParam(name = "from", required = false) @org.springframework.format.annotation.DateTimeFormat(iso = org.springframework.format.annotation.DateTimeFormat.ISO.DATE) java.time.LocalDate from,
            @RequestParam(name = "to", required = false) @org.springframework.format.annotation.DateTimeFormat(iso = org.springframework.format.annotation.DateTimeFormat.ISO.DATE) java.time.LocalDate to,
            @RequestParam(name = "type", required = false) com.wallet.modules.wallet.TransactionType type,
            @RequestParam(name = "status", required = false) com.wallet.modules.wallet.TransactionStatus status,
            @PageableDefault(size = 20, sort = "createdAt", direction = Sort.Direction.DESC) Pageable pageable) {
        UUID userId = getCurrentUserId();
        if (from != null && to != null) {
            if (from.isAfter(to)) {
                throw new AppException(ErrorCode.DATE_RANGE_INVALID, "Ngày bắt đầu phải trước hoặc bằng ngày kết thúc");
            }
            if (java.time.temporal.ChronoUnit.DAYS.between(from, to) > 366) {
                throw new AppException(ErrorCode.DATE_RANGE_INVALID, "Khoảng thời gian vượt quá 366 ngày");
            }
        }
        List<TransactionResponse> items = transactionQueryService.getUserTransactions(userId, from, to, type, status, pageable).getContent();
        return ResponseEntity.ok(ApiResponse.ok(items));
    }
}
