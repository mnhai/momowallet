package com.wallet.modules.ekyc;

public interface EkycProvider {

    EkycVerificationResult verify(String frontUrl, String backUrl, String selfieUrl);
}
