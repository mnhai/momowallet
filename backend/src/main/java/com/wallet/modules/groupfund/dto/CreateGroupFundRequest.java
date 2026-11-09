package com.wallet.modules.groupfund.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

public record CreateGroupFundRequest(
        @NotBlank(message = "Tên quỹ nhóm không được để trống")
        @Size(max = 60, message = "Tên quỹ nhóm không quá 60 ký tự")
        String name,

        @Size(max = 500, message = "Mô tả không quá 500 ký tự")
        String description,

        @Size(max = 500, message = "Mô tả mục tiêu không quá 500 ký tự")
        String goalDescription,

        @Positive(message = "Số tiền mục tiêu phải lớn hơn 0")
        Long targetAmount,

        @Size(max = 500, message = "Quy tắc đóng góp không quá 500 ký tự")
        String contributionRuleText,

        @Positive(message = "Mức đóng góp tối thiểu phải lớn hơn 0")
        Long minContribution,

        @Positive(message = "Hạn mức rút tối đa mỗi lần phải lớn hơn 0")
        Long maxWithdrawPerTxn
) {
}
