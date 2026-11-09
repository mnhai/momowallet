package com.wallet.modules.savings;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.savings.dto.TermProductResponse;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class SavingsProductService {

    private final TermProductRepository termProductRepository;

    public SavingsProductService(TermProductRepository termProductRepository) {
        this.termProductRepository = termProductRepository;
    }

    @Transactional(readOnly = true)
    public List<TermProductResponse> getActiveProducts() {
        return termProductRepository.findAllByIsActiveTrueOrderBySortOrderAsc()
                .stream()
                .map(TermProductResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public TermProduct getActiveProductByCode(String code) {
        return termProductRepository.findByCodeAndIsActiveTrue(code)
                .orElseThrow(() -> new AppException(ErrorCode.SAVINGS_PRODUCT_NOT_FOUND, "Không tìm thấy gói tiết kiệm kỳ hạn: " + code));
    }
}
