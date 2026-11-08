package com.wallet.modules.wallet;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

@Service
public class WalletService {

    private final AccountRepository accountRepository;

    public WalletService(AccountRepository accountRepository) {
        this.accountRepository = accountRepository;
    }

    /**
     * Creates the default MAIN_WALLET for a user.
     * Idempotent: returns the existing wallet if already created.
     */
    @Transactional
    public Account createMainWallet(UUID userId) {
        Optional<Account> existingWallet = accountRepository.findByOwnerUserIdAndType(userId, AccountType.MAIN_WALLET);
        if (existingWallet.isPresent()) {
            return existingWallet.get();
        }

        Account wallet = Account.builder()
                .id(UUID.randomUUID())
                .ownerUserId(userId)
                .type(AccountType.MAIN_WALLET)
                .balance(0L)
                .heldBalance(0L)
                .currency("VND")
                .status(AccountStatus.ACTIVE)
                .allowNegative(false)
                .build();

        return accountRepository.save(wallet);
    }

    /**
     * Retrieves the MAIN_WALLET for a given user.
     * Throws WALLET_NOT_FOUND if the user does not have a main wallet.
     */
    @Transactional(readOnly = true)
    public Account getMainWallet(UUID userId) {
        return accountRepository.findByOwnerUserIdAndType(userId, AccountType.MAIN_WALLET)
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND, "Không tìm thấy ví thanh toán chính"));
    }

    /**
     * Returns WalletResponse containing balance, held balance, available balance, currency, and status.
     */
    @Transactional(readOnly = true)
    public WalletResponse getWalletInfo(UUID userId) {
        Account wallet = getMainWallet(userId);
        return WalletResponse.fromAccount(wallet);
    }
}
