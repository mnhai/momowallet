package com.wallet.modules.bank;

import org.springframework.stereotype.Component;

import java.text.Normalizer;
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

    private String normalizeName(String input) {
        if (input == null) return "";
        String nfd = Normalizer.normalize(input.trim().toUpperCase(), Normalizer.Form.NFD);
        return DIACRITICS_PATTERN.matcher(nfd).replaceAll("").replace("Đ", "D");
    }
}
