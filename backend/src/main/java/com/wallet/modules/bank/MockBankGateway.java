package com.wallet.modules.bank;

import org.springframework.stereotype.Component;

import java.text.Normalizer;
import java.util.UUID;
import java.util.regex.Pattern;

@Component
public class MockBankGateway implements BankGateway {

    private static final Pattern DIACRITICS_PATTERN = Pattern.compile("\\p{InCombiningDiacriticalMarks}+");

    @Override
    public VerifyResult verifyAccount(String bankCode, String accountNumber, String accountHolderName) {
        if (accountNumber != null && accountNumber.contains("9999")) {
            return new VerifyResult(false, null, "ACCOUNT_INVALID", "Tài khoản không tồn tại hoặc không hợp lệ tại ngân hàng");
        }

        String normalizedName = normalizeName(accountHolderName);
        return new VerifyResult(true, normalizedName, "SUCCESS", "Xác minh tài khoản thành công");
    }

    @Override
    public UnlinkResult unlink(String bankRef) {
        return new UnlinkResult(true, "CONFIRMED", "Hủy liên kết thành công");
    }

    @Override
    public BankTransferResult charge(String bankRef, Long amount, String txnCode) {
        if (bankRef != null && bankRef.contains("9999")) {
            return new BankTransferResult(false, false, bankRef, "ERR_REJECTED", "Giao dịch bị ngân hàng từ chối", null);
        }
        if (amount != null && amount == 9999999L) {
            return new BankTransferResult(false, true, bankRef, "ERR_TIMEOUT", "Hết thời gian chờ phản hồi ngân hàng", null);
        }
        return new BankTransferResult(true, false, bankRef, "00", "Thành công", "EXT-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase());
    }

    @Override
    public BankTransferResult payout(String bankRef, Long amount, String txnCode) {
        if (bankRef != null && bankRef.contains("9999")) {
            return new BankTransferResult(false, false, bankRef, "ERR_REJECTED", "Giao dịch bị ngân hàng từ chối", null);
        }
        if (amount != null && amount == 9999999L) {
            return new BankTransferResult(false, true, bankRef, "ERR_TIMEOUT", "Hết thời gian chờ phản hồi ngân hàng", null);
        }
        return new BankTransferResult(true, false, bankRef, "00", "Thành công", "EXT-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase());
    }

    private String normalizeName(String input) {
        if (input == null) return "";
        String nfd = Normalizer.normalize(input.trim().toUpperCase(), Normalizer.Form.NFD);
        return DIACRITICS_PATTERN.matcher(nfd).replaceAll("").replace("Đ", "D");
    }
}
