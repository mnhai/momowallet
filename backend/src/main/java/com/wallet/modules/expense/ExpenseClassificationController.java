package com.wallet.modules.expense;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.expense.dto.AssignCategoryRequest;
import com.wallet.modules.expense.dto.ExpenseCategoryResponse;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
public class ExpenseClassificationController {

    private final ExpenseClassificationService classificationService;

    public ExpenseClassificationController(ExpenseClassificationService classificationService) {
        this.classificationService = classificationService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @PutMapping(path = {"/transactions/{id}/category", "/expense/transactions/{id}/category"})
    public ResponseEntity<ApiResponse<ExpenseCategoryResponse>> assignCategory(
            @PathVariable("id") UUID transactionId,
            @RequestBody @Valid AssignCategoryRequest request) {
        UUID userId = getCurrentUserId();
        ExpenseCategoryResponse response = classificationService.assignCategory(userId, transactionId, request.categoryId());
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
