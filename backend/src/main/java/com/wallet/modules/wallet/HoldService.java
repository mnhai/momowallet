package com.wallet.modules.wallet;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.UUID;

@Service
public class HoldService {

    private final AccountRepository accountRepository;
    private final AccountHoldRepository accountHoldRepository;

    public HoldService(AccountRepository accountRepository,
                       AccountHoldRepository accountHoldRepository) {
        this.accountRepository = accountRepository;
        this.accountHoldRepository = accountHoldRepository;
    }

    @Transactional
    public AccountHold createHold(UUID accountId, UUID transactionId, Long amount) {
        if (amount == null || amount <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền tạm giữ không hợp lệ");
        }

        Account account = accountRepository.findByIdForUpdate(accountId)
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND, "Không tìm thấy tài khoản"));

        if (!account.isAllowNegative() && account.getAvailableBalance() < amount) {
            throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
        }

        account.setHeldBalance(account.getHeldBalance() + amount);
        accountRepository.save(account);

        AccountHold hold = AccountHold.builder()
                .accountId(accountId)
                .transactionId(transactionId)
                .amount(amount)
                .status(HoldStatus.ACTIVE)
                .build();

        return accountHoldRepository.save(hold);
    }

    @Transactional
    public AccountHold captureHold(UUID transactionId) {
        AccountHold hold = accountHoldRepository.findByTransactionIdAndStatus(transactionId, HoldStatus.ACTIVE)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Không tìm thấy khoản tạm giữ đang hoạt động"));

        Account account = accountRepository.findByIdForUpdate(hold.getAccountId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND, "Không tìm thấy tài khoản"));

        long newHeldBalance = Math.max(0, account.getHeldBalance() - hold.getAmount());
        account.setHeldBalance(newHeldBalance);
        accountRepository.save(account);

        hold.setStatus(HoldStatus.CAPTURED);
        hold.setResolvedAt(OffsetDateTime.now());

        return accountHoldRepository.save(hold);
    }

    @Transactional
    public AccountHold releaseHold(UUID transactionId) {
        AccountHold hold = accountHoldRepository.findByTransactionIdAndStatus(transactionId, HoldStatus.ACTIVE)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Không tìm thấy khoản tạm giữ đang hoạt động"));

        Account account = accountRepository.findByIdForUpdate(hold.getAccountId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND, "Không tìm thấy tài khoản"));

        long newHeldBalance = Math.max(0, account.getHeldBalance() - hold.getAmount());
        account.setHeldBalance(newHeldBalance);
        accountRepository.save(account);

        hold.setStatus(HoldStatus.RELEASED);
        hold.setResolvedAt(OffsetDateTime.now());

        return accountHoldRepository.save(hold);
    }
}
