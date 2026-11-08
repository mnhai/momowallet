package com.wallet.modules.config.service;

import com.wallet.modules.config.entity.AppConfig;
import com.wallet.modules.config.repository.AppConfigRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@Service
public class AppConfigService {

    private final AppConfigRepository repository;

    public AppConfigService(AppConfigRepository repository) {
        this.repository = repository;
    }

    @Transactional(readOnly = true)
    public String getString(String key, String defaultValue) {
        return repository.findActiveByKey(key, OffsetDateTime.now())
                .map(AppConfig::getValue)
                .orElse(defaultValue);
    }

    @Transactional(readOnly = true)
    public long getLong(String key, long defaultValue) {
        String val = getString(key, null);
        if (val == null) return defaultValue;
        try {
            return Long.parseLong(val.trim());
        } catch (NumberFormatException e) {
            return defaultValue;
        }
    }

    @Transactional(readOnly = true)
    public int getInt(String key, int defaultValue) {
        String val = getString(key, null);
        if (val == null) return defaultValue;
        try {
            return Integer.parseInt(val.trim());
        } catch (NumberFormatException e) {
            return defaultValue;
        }
    }

    @Transactional(readOnly = true)
    public BigDecimal getBigDecimal(String key, BigDecimal defaultValue) {
        String val = getString(key, null);
        if (val == null) return defaultValue;
        try {
            return new BigDecimal(val.trim());
        } catch (Exception e) {
            return defaultValue;
        }
    }

    @Transactional(readOnly = true)
    public boolean getBoolean(String key, boolean defaultValue) {
        String val = getString(key, null);
        if (val == null) return defaultValue;
        return Boolean.parseBoolean(val.trim());
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getAllActiveConfigs() {
        List<AppConfig> configs = repository.findAllActive(OffsetDateTime.now());
        Map<String, Object> map = new HashMap<>();
        for (AppConfig config : configs) {
            map.put(config.getKey(), parseConfigValue(config));
        }
        return map;
    }

    private Object parseConfigValue(AppConfig config) {
        String type = config.getDataType();
        String val = config.getValue();
        if ("NUMBER".equalsIgnoreCase(type)) {
            try {
                if (val.contains(".")) {
                    return Double.parseDouble(val);
                }
                return Long.parseLong(val);
            } catch (NumberFormatException e) {
                return val;
            }
        } else if ("BOOLEAN".equalsIgnoreCase(type)) {
            return Boolean.parseBoolean(val);
        }
        return val;
    }
}

