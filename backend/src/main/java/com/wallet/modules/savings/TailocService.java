package com.wallet.modules.savings;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.common.idempotency.IdempotencyRecord;
import com.wallet.common.idempotency.IdempotencyService;
import com.wallet.common.outbox.OutboxPublisher;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.config.service.AppConfigService;
import com.wallet.modules.savings.dto.*;
import com.wallet.modules.wallet.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class TailocService {

    private final TailocAccountRepository tailocAccountRepository;
    private final TailocInterestDailyRepository tailocInterestDailyRepository;
    private final WalletService walletService;
    private final AccountRepository accountRepository;
    private final TransactionRepository transactionRepository;
    private final LedgerService ledgerService;
    private final AppConfigService appConfigService;
    private final StepUpService stepUpService;
    private final IdempotencyService idempotencyService;
    private final OutboxPublisher outboxPublisher;
    private final ObjectMapper objectMapper;

    public TailocService(TailocAccountRepository tailocAccountRepository,
                         TailocInterestDailyRepository tailocInterestDailyRepository,
                         WalletService walletService,
                         AccountRepository accountRepository,
                         TransactionRepository transactionRepository,
                         LedgerService ledgerService,
                         AppConfigService appConfigService,
                         StepUpService stepUpService,
                         IdempotencyService idempotencyService,
                         OutboxPublisher outboxPublisher,
                         ObjectMapper objectMapper) {
        this.tailocAccountRepository = tailocAccountRepository;
        this.tailocInterestDailyRepository = tailocInterestDailyRepository;
        this.walletService = walletService;
        this.accountRepository = accountRepository;
        this.transactionRepository = transactionRepository;
        this.ledgerService = ledgerService;
        this.appConfigService = appConfigService;
        this.stepUpService = stepUpService;
        this.idempotencyService = idempotencyService;
        this.outboxPublisher = outboxPublisher;
        this.objectMapper = objectMapper;
    }

    @Transactional
    public TailocAccount getOrCreateTailocAccount(UUID userId) {
        return tailocAccountRepository.findByUserId(userId).orElseGet(() -> {
            Account account = Account.builder()
                    .id(UUID.randomUUID())
                    .ownerUserId(userId)
                    .type(AccountType.TAILOC_SAVINGS)
                    .balance(0L)
                    .heldBalance(0L)
                    .currency("VND")
                    .status(AccountStatus.ACTIVE)
                    .allowNegative(false)
                    .build();
            account = accountRepository.save(account);

            TailocAccount tailoc = TailocAccount.builder()
                    .id(UUID.randomUUID())
                    .userId(userId)
                    .accountId(account.getId())
                    .status(TailocStatus.ACTIVE)
                    .build();
            return tailocAccountRepository.save(tailoc);
        });
    }

    @Transactional(readOnly = true)
    public TailocOverviewResponse getOverview(UUID userId) {
        TailocAccount tailoc = getOrCreateTailocAccount(userId);
        Account account = accountRepository.findById(tailoc.getAccountId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        BigDecimal annualRate = getTailocAnnualRate();
        BigDecimal accruedInterestUncredited = tailocInterestDailyRepository
                .sumInterestByAccountIdAndStatus(tailoc.getId(), InterestStatus.ACCRUED);
        BigDecimal totalInterestCredited = tailocInterestDailyRepository
                .sumInterestByAccountIdAndStatus(tailoc.getId(), InterestStatus.CREDITED);

        long balance = account.getBalance();
        long estimatedToday = BigDecimal.valueOf(balance)
                .multiply(annualRate)
                .divide(BigDecimal.valueOf(365), 0, RoundingMode.FLOOR)
                .longValue();

        return TailocOverviewResponse.builder()
                .tailocAccountId(tailoc.getId())
                .accountId(tailoc.getAccountId())
                .balance(balance)
                .annualRate(annualRate)
                .accruedInterestUncredited(accruedInterestUncredited)
                .totalInterestCredited(totalInterestCredited)
                .estimatedTodayInterest(estimatedToday)
                .status(tailoc.getStatus())
                .build();
    }

    @Transactional
    public TailocOverviewResponse deposit(UUID userId, TailocDepositRequest req, String authToken, String idempotencyKey) {
        String requestHash = IdempotencyService.computeHash(userId + ":TAILOC_DEP:" + req.amount());

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            Optional<IdempotencyRecord> cached = idempotencyService.claim(idempotencyKey, userId, requestHash, 3600);
            if (cached.isPresent() && cached.get().getResponseBody() != null) {
                try {
                    return objectMapper.readValue(cached.get().getResponseBody(), TailocOverviewResponse.class);
                } catch (JsonProcessingException e) {
                    throw new RuntimeException("Could not deserialize cached response", e);
                }
            }
        }

        if (authToken != null && !authToken.isBlank()) {
            stepUpService.consumeAuthToken(authToken, "TAILOC_DEPOSIT", userId.toString(), null);
        }

        long minDeposit = appConfigService.getLong("savings.min_deposit", 100000L);
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.SAVINGS_AMOUNT_INVALID, "Số tiền nạp phải lớn hơn 0");
        }
        if (req.amount() < minDeposit) {
            throw new AppException(ErrorCode.MIN_DEPOSIT_AMOUNT_NOT_MET, "Số tiền gửi tối thiểu là " + minDeposit + " VND");
        }

        TailocAccount tailoc = getOrCreateTailocAccount(userId);
        if (tailoc.getStatus() != TailocStatus.ACTIVE) {
            throw new AppException(ErrorCode.TAILOC_SUSPENDED, "Ví Tài Lộc đang bị tạm khóa");
        }

        Account mainWallet = walletService.getMainWallet(userId);
        Account lockedMain = accountRepository.findByIdForUpdate(mainWallet.getId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        if (lockedMain.getAvailableBalance() < req.amount()) {
            throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
        }

        Account lockedTailoc = accountRepository.findByIdForUpdate(tailoc.getAccountId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        String txnCode = "TLC" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.TAILOC_DEPOSIT)
                .status(TransactionStatus.SUCCESS)
                .amount(req.amount())
                .fee(0L)
                .initiatorUserId(userId)
                .counterpartyUserId(null)
                .note("Nạp tiền vào Ví Tài Lộc")
                .idempotencyKey(idempotencyKey)
                .requestHash(requestHash)
                .completedAt(OffsetDateTime.now())
                .build();
        txn = transactionRepository.save(txn);

        List<PostEntry> entries = List.of(
                new PostEntry(lockedMain.getId(), LedgerDirection.DEBIT, req.amount(), -req.amount()),
                new PostEntry(lockedTailoc.getId(), LedgerDirection.CREDIT, req.amount(), req.amount())
        );
        ledgerService.executePosting(txn, entries);

        outboxPublisher.publish("TAILOC_DEPOSITED", "TAILOC_ACCOUNT", tailoc.getId().toString(), tailoc);

        TailocOverviewResponse response = getOverview(userId);

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            try {
                idempotencyService.complete(idempotencyKey, userId, 200, objectMapper.writeValueAsString(response));
            } catch (JsonProcessingException e) {
                // non-fatal
            }
        }

        return response;
    }

    @Transactional
    public TailocOverviewResponse withdraw(UUID userId, TailocWithdrawRequest req, String authToken, String idempotencyKey) {
        String requestHash = IdempotencyService.computeHash(userId + ":TAILOC_WDL:" + req.amount());

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            Optional<IdempotencyRecord> cached = idempotencyService.claim(idempotencyKey, userId, requestHash, 3600);
            if (cached.isPresent() && cached.get().getResponseBody() != null) {
                try {
                    return objectMapper.readValue(cached.get().getResponseBody(), TailocOverviewResponse.class);
                } catch (JsonProcessingException e) {
                    throw new RuntimeException("Could not deserialize cached response", e);
                }
            }
        }

        if (authToken != null && !authToken.isBlank()) {
            stepUpService.consumeAuthToken(authToken, "TAILOC_WITHDRAW", userId.toString(), null);
        }

        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.SAVINGS_AMOUNT_INVALID, "Số tiền rút phải lớn hơn 0");
        }

        TailocAccount tailoc = getOrCreateTailocAccount(userId);
        if (tailoc.getStatus() != TailocStatus.ACTIVE) {
            throw new AppException(ErrorCode.TAILOC_SUSPENDED, "Ví Tài Lộc đang bị tạm khóa");
        }

        Account lockedTailoc = accountRepository.findByIdForUpdate(tailoc.getAccountId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        if (lockedTailoc.getAvailableBalance() < req.amount()) {
            throw new AppException(ErrorCode.WITHDRAW_EXCEEDS_BALANCE, "Số tiền rút vượt quá số dư khả dụng");
        }

        Account mainWallet = walletService.getMainWallet(userId);
        Account lockedMain = accountRepository.findByIdForUpdate(mainWallet.getId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        String txnCode = "TLW" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.TAILOC_WITHDRAW)
                .status(TransactionStatus.SUCCESS)
                .amount(req.amount())
                .fee(0L)
                .initiatorUserId(userId)
                .counterpartyUserId(null)
                .note("Rút tiền từ Ví Tài Lộc về ví chính")
                .idempotencyKey(idempotencyKey)
                .requestHash(requestHash)
                .completedAt(OffsetDateTime.now())
                .build();
        txn = transactionRepository.save(txn);

        List<PostEntry> entries = List.of(
                new PostEntry(lockedTailoc.getId(), LedgerDirection.DEBIT, req.amount(), -req.amount()),
                new PostEntry(lockedMain.getId(), LedgerDirection.CREDIT, req.amount(), req.amount())
        );
        ledgerService.executePosting(txn, entries);

        outboxPublisher.publish("TAILOC_WITHDRAWN", "TAILOC_ACCOUNT", tailoc.getId().toString(), tailoc);

        TailocOverviewResponse response = getOverview(userId);

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            try {
                idempotencyService.complete(idempotencyKey, userId, 200, objectMapper.writeValueAsString(response));
            } catch (JsonProcessingException e) {
                // non-fatal
            }
        }

        return response;
    }

    @Transactional(readOnly = true)
    public List<TailocInterestRecordResponse> getInterestHistory(UUID userId) {
        TailocAccount tailoc = getOrCreateTailocAccount(userId);
        return tailocInterestDailyRepository.findAllByTailocAccountIdOrderByAccrualDateDesc(tailoc.getId())
                .stream()
                .map(TailocInterestRecordResponse::from)
                .toList();
    }

    public BigDecimal getTailocAnnualRate() {
        return appConfigService.getBigDecimal("savings.tailoc.annual_rate", new BigDecimal("0.01000"));
    }
}
