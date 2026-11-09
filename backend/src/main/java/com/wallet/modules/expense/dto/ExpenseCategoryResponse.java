package com.wallet.modules.expense.dto;

import com.wallet.modules.expense.ExpenseCategory;
import lombok.Builder;

import java.util.UUID;

@Builder
public record ExpenseCategoryResponse(
        UUID id,
        String code,
        String nameVi,
        String nameEn,
        String icon,
        Integer sortOrder
) {
    public static ExpenseCategoryResponse from(ExpenseCategory category) {
        if (category == null) return null;
        return ExpenseCategoryResponse.builder()
                .id(category.getId())
                .code(category.getCode())
                .nameVi(category.getNameVi())
                .nameEn(category.getNameEn())
                .icon(category.getIcon())
                .sortOrder(category.getSortOrder())
                .build();
    }
}
