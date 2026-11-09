package com.wallet.modules.expense.dto;

import jakarta.validation.constraints.NotNull;

import java.util.UUID;

public record AssignCategoryRequest(
        @NotNull(message = "categoryId không được để trống")
        UUID categoryId
) {}
