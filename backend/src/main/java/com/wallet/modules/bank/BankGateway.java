package com.wallet.modules.bank;

public interface BankGateway {

    record VerifyResult(boolean success, String accountHolderName, String responseCode, String message) {}

    record UnlinkResult(boolean success, String status, String message) {}

    VerifyResult verifyAccount(String bankCode, String accountNumber, String accountHolderName);

    UnlinkResult unlink(String bankRef);
}
