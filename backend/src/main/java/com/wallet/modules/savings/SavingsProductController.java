package com.wallet.modules.savings;

import com.wallet.common.api.ApiResponse;
import com.wallet.modules.savings.dto.TermProductResponse;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/savings/products")
public class SavingsProductController {

    private final SavingsProductService savingsProductService;

    public SavingsProductController(SavingsProductService savingsProductService) {
        this.savingsProductService = savingsProductService;
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<TermProductResponse>>> getProducts() {
        List<TermProductResponse> products = savingsProductService.getActiveProducts();
        return ResponseEntity.ok(ApiResponse.ok(products));
    }
}
