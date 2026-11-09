package com.wallet.modules.expense;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.expense.dto.ExpenseCategoryResponse;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
@Transactional(readOnly = true)
public class ExpenseCategoryService {

    private final ExpenseCategoryRepository categoryRepository;

    public ExpenseCategoryService(ExpenseCategoryRepository categoryRepository) {
        this.categoryRepository = categoryRepository;
    }

    public List<ExpenseCategoryResponse> getActiveCategories() {
        return categoryRepository.findAllByIsActiveTrueOrderBySortOrderAsc().stream()
                .map(ExpenseCategoryResponse::from)
                .toList();
    }

    public ExpenseCategory getCategoryById(UUID categoryId) {
        return categoryRepository.findByIdAndIsActiveTrue(categoryId)
                .orElseThrow(() -> new AppException(ErrorCode.CATEGORY_INVALID));
    }
}
