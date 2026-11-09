package com.wallet.modules.bnpl.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

@JsonIgnoreProperties(ignoreUnknown = true)
public record BnplRegisterRequest(
        String termsVersion
) {
}
