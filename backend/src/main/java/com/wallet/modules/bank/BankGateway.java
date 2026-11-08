package com.wallet.modules.bank;

public interface BankGateway {

    record VerifyResult(boolean success, String accountHolderName, String responseCode, String message) {}

    record UnlinkResult(boolean success, String status, String message) {}

    record BankTransferResult(boolean success, boolean timeout, String bankRef, String responseCode, String message, String externalRef) {}

    VerifyResult verifyAccount(String bankCode, String accountNumber, String accountHolderName);

    UnlinkResult unlink(String bankRef);

    BankTransferResult charge(String bankRef, Long amount, String txnCode);

    BankTransferResult payout(String bankRef, Long amount, String txnCode);
}
