package com.wallet.modules.config.controller;

import com.wallet.common.api.ApiResponse;
import com.wallet.modules.config.dto.AppConfigResponse;
import com.wallet.modules.config.service.AppConfigService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
@RequestMapping("/config")
public class AppConfigController {

    private final AppConfigService appConfigService;

    public AppConfigController(AppConfigService appConfigService) {
        this.appConfigService = appConfigService;
    }

    @GetMapping("/app")
    public ResponseEntity<ApiResponse<AppConfigResponse>> getAppConfigs() {
        Map<String, Object> configs = appConfigService.getAllActiveConfigs();
        return ResponseEntity.ok(ApiResponse.ok(new AppConfigResponse(configs)));
    }
}

