package com.wallet.modules.savings;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.common.idempotency.IdempotencyRecord;
import com.wallet.common.idempotency.IdempotencyService;
import com.wallet.common.outbox.OutboxPublisher;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.savings.dto.*;
import com.wallet.modules.wallet.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class TermDepositService {

    public static final UUID SYS_INTEREST_EXPENSE_ACCOUNT_ID = UUID.fromString("00000000-0000-0000-0000-000000000003");
    private static final ZoneId VN_ZONE = ZoneId.of("Asia/Ho_Chi_Minh");
    private static final long MIN_SAVINGS_AMOUNT = 100000L;

    private final SavingsProductService savingsProductService;
    private final TermDepositRepository termDepositRepository;
    private final WalletService walletService;
    private final AccountRepository accountRepository;
    private final TransactionRepository transactionRepository;
    private final LedgerService ledgerService;
    private final StepUpService stepUpService;
    private final IdempotencyService idempotencyService;
    private final OutboxPublisher outboxPublisher;
    private final ObjectMapper objectMapper;

    public TermDepositService(SavingsProductService savingsProductService,
                              TermDepositRepository termDepositRepository,
                              WalletService walletService,
                              AccountRepository accountRepository,
                              TransactionRepository transactionRepository,
                              LedgerService ledgerService,
                              StepUpService stepUpService,
                              IdempotencyService idempotencyService,
                              OutboxPublisher outboxPublisher,
                              ObjectMapper objectMapper) {
        this.savingsProductService = savingsProductService;
        this.termDepositRepository = termDepositRepository;
        this.walletService = walletService;
        this.accountRepository = accountRepository;
        this.transactionRepository = transactionRepository;
        this.ledgerService = ledgerService;
        this.stepUpService = stepUpService;
        this.idempotencyService = idempotencyService;
        this.outboxPublisher = outboxPublisher;
        this.objectMapper = objectMapper;
    }

    @Transactional(readOnly = true)
    public TermDepositPreviewResponse previewOpen(UUID userId, TermDepositPreviewRequest req) {
        TermProduct product = savingsProductService.getActiveProductByCode(req.productCode());

        validateDepositAmount(req.amount(), product);

        Account wallet = walletService.getMainWallet(userId);
        if (wallet.getAvailableBalance() < req.amount()) {
            throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
        }

        LocalDate openDate = LocalDate.now(VN_ZONE);
        LocalDate maturityDate = openDate.plusDays(product.getTermDays());

        long expectedInterest = calculateInterest(req.amount(), product.getAnnualRate(), product.getTermDays());

        return TermDepositPreviewResponse.builder()
                .productCode(product.getCode())
                .productName(product.getName())
                .amount(req.amount())
                .annualRate(product.getAnnualRate())
                .earlyWithdrawRate(product.getEarlyWithdrawRate())
                .termDays(product.getTermDays())
                .openDate(openDate)
                .maturityDate(maturityDate)
                .expectedInterest(expectedInterest)
                .build();
    }

    @Transactional
    public TermDepositResponse openTermDeposit(UUID userId, TermDepositOpenRequest req, String authToken, String idempotencyKey) {
        String requestHash = IdempotencyService.computeHash(userId + ":" + req.productCode() + ":" + req.amount());

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            Optional<IdempotencyRecord> cached = idempotencyService.claim(idempotencyKey, userId, requestHash, 3600);
            if (cached.isPresent() && cached.get().getResponseBody() != null) {
                try {
                    return objectMapper.readValue(cached.get().getResponseBody(), TermDepositResponse.class);
                } catch (JsonProcessingException e) {
                    throw new RuntimeException("Could not deserialize cached response", e);
                }
            }
        }

        if (authToken != null && !authToken.isBlank()) {
            stepUpService.consumeAuthToken(authToken, "TERM_DEPOSIT_OPEN", userId.toString(), null);
        }

        TermProduct product = savingsProductService.getActiveProductByCode(req.productCode());
        validateDepositAmount(req.amount(), product);

        Account mainWallet = walletService.getMainWallet(userId);
        Account lockedWallet = accountRepository.findByIdForUpdate(mainWallet.getId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        if (lockedWallet.getAvailableBalance() < req.amount()) {
            throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
        }

        // 1. Create Account for Term Deposit
        Account depositAccount = Account.builder()
                .id(UUID.randomUUID())
                .ownerUserId(userId)
                .type(AccountType.TERM_DEPOSIT)
                .balance(0L)
                .heldBalance(0L)
                .currency("VND")
                .status(AccountStatus.ACTIVE)
                .allowNegative(false)
                .build();
        depositAccount = accountRepository.save(depositAccount);

        // 2. Create Transaction
        String txnCode = "SAV" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.TERM_DEPOSIT_OPEN)
                .status(TransactionStatus.SUCCESS)
                .amount(req.amount())
                .fee(0L)
                .initiatorUserId(userId)
                .counterpartyUserId(null)
                .note("Mở sổ tiết kiệm: " + product.getName())
                .idempotencyKey(idempotencyKey)
                .requestHash(requestHash)
                .completedAt(OffsetDateTime.now())
                .build();
        txn = transactionRepository.save(txn);

        // 3. Post to Ledger: mainWallet -req.amount, depositAccount +req.amount
        List<PostEntry> entries = List.of(
                new PostEntry(lockedWallet.getId(), LedgerDirection.DEBIT, req.amount(), -req.amount()),
                new PostEntry(depositAccount.getId(), LedgerDirection.CREDIT, req.amount(), req.amount())
        );
        ledgerService.executePosting(txn, entries);

        // 4. Create TermDeposit entity
        OffsetDateTime now = OffsetDateTime.now();
        LocalDate openDate = now.atZoneSameInstant(VN_ZONE).toLocalDate();
        LocalDate maturityDate = openDate.plusDays(product.getTermDays());

        TermDeposit termDeposit = TermDeposit.builder()
                .id(UUID.randomUUID())
                .userId(userId)
                .accountId(depositAccount.getId())
                .productCode(product.getCode())
                .termDays(product.getTermDays())
                .annualRate(product.getAnnualRate())
                .earlyWithdrawRate(product.getEarlyWithdrawRate())
                .principalInitial(req.amount())
                .principalRemaining(req.amount())
                .interestPaidTotal(0L)
                .openedAt(now)
                .maturityDate(maturityDate)
                .status(DepositStatus.ACTIVE)
                .openTransactionId(txn.getId())
                .build();
        termDeposit = termDepositRepository.save(termDeposit);

        // 5. Outbox publish
        outboxPublisher.publish("SAVINGS_DEPOSIT_OPENED", "TERM_DEPOSIT", termDeposit.getId().toString(), termDeposit);

        TermDepositResponse response = mapToResponse(termDeposit);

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
    public List<TermDepositResponse> getDeposits(UUID userId) {
        return termDepositRepository.findAllByUserIdOrderByCreatedAtDesc(userId)
                .stream()
                .map(this::mapToResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public TermDepositResponse getDepositDetail(UUID userId, UUID depositId) {
        TermDeposit deposit = termDepositRepository.findByIdAndUserId(depositId, userId)
                .orElseThrow(() -> new AppException(ErrorCode.SAVINGS_DEPOSIT_NOT_FOUND));
        return mapToResponse(deposit);
    }

    @Transactional(readOnly = true)
    public TermDepositSettlePreviewResponse previewSettle(UUID userId, UUID depositId, TermDepositSettlePreviewRequest req) {
        TermDeposit deposit = termDepositRepository.findByIdAndUserId(depositId, userId)
                .orElseThrow(() -> new AppException(ErrorCode.SAVINGS_DEPOSIT_NOT_FOUND));

        if (deposit.getStatus() != DepositStatus.ACTIVE) {
            throw new AppException(ErrorCode.DEPOSIT_NOT_ACTIVE);
        }

        long settleAmount = (req != null && req.amount() != null && req.amount() > 0)
                ? req.amount()
                : deposit.getPrincipalRemaining();

        validateSettleAmount(deposit, settleAmount);

        long remainingAfter = deposit.getPrincipalRemaining() - settleAmount;

        LocalDate today = LocalDate.now(VN_ZONE);
        LocalDate openDate = deposit.getOpenedAt().atZoneSameInstant(VN_ZONE).toLocalDate();
        long daysElapsed = Math.max(0, ChronoUnit.DAYS.between(openDate, today));
        boolean isEarly = today.isBefore(deposit.getMaturityDate());

        BigDecimal rate = isEarly ? deposit.getEarlyWithdrawRate() : deposit.getAnnualRate();
        long days = isEarly ? daysElapsed : deposit.getTermDays();
        long interest = calculateInterest(settleAmount, rate, days);
        long payout = settleAmount + interest;

        String warning = isEarly
                ? "Rút trước hạn sẽ áp dụng lãi suất không kỳ hạn 0.1%/năm thay vì lãi suất cam kết ban đầu."
                : null;

        return TermDepositSettlePreviewResponse.builder()
                .depositId(deposit.getId())
                .principalRemaining(deposit.getPrincipalRemaining())
                .settleAmount(settleAmount)
                .isEarly(isEarly)
                .appliedRate(rate)
                .daysElapsed(days)
                .interest(interest)
                .payout(payout)
                .remainingAfter(remainingAfter)
                .warning(warning)
                .build();
    }

    @Transactional
    public TermDepositSettleResponse settleTermDeposit(UUID userId, UUID depositId, TermDepositSettleRequest req, String authToken, String idempotencyKey) {
        String requestHash = IdempotencyService.computeHash(userId + ":" + depositId + ":" + (req != null ? req.amount() : "ALL"));

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            Optional<IdempotencyRecord> cached = idempotencyService.claim(idempotencyKey, userId, requestHash, 3600);
            if (cached.isPresent() && cached.get().getResponseBody() != null) {
                try {
                    return objectMapper.readValue(cached.get().getResponseBody(), TermDepositSettleResponse.class);
                } catch (JsonProcessingException e) {
                    throw new RuntimeException("Could not deserialize cached response", e);
                }
            }
        }

        if (authToken != null && !authToken.isBlank()) {
            stepUpService.consumeAuthToken(authToken, "TERM_DEPOSIT_SETTLE", userId.toString(), null);
        }

        TermDeposit deposit = termDepositRepository.findByIdAndUserIdForUpdate(depositId, userId)
                .orElseThrow(() -> new AppException(ErrorCode.SAVINGS_DEPOSIT_NOT_FOUND));

        if (deposit.getStatus() != DepositStatus.ACTIVE) {
            throw new AppException(ErrorCode.DEPOSIT_NOT_ACTIVE);
        }

        long settleAmount = (req != null && req.amount() != null && req.amount() > 0)
                ? req.amount()
                : deposit.getPrincipalRemaining();

        validateSettleAmount(deposit, settleAmount);

        long remainingAfter = deposit.getPrincipalRemaining() - settleAmount;

        LocalDate today = LocalDate.now(VN_ZONE);
        LocalDate openDate = deposit.getOpenedAt().atZoneSameInstant(VN_ZONE).toLocalDate();
        long daysElapsed = Math.max(0, ChronoUnit.DAYS.between(openDate, today));
        boolean isEarly = today.isBefore(deposit.getMaturityDate());

        BigDecimal rate = isEarly ? deposit.getEarlyWithdrawRate() : deposit.getAnnualRate();
        long days = isEarly ? daysElapsed : deposit.getTermDays();
        long interest = calculateInterest(settleAmount, rate, days);
        long payout = settleAmount + interest;

        // Ledger:
        // termDepositAccount: -settleAmount (DEBIT)
        // SYS_INTEREST_EXPENSE: -interest (DEBIT, if interest > 0)
        // mainWallet: +payout (CREDIT)
        // Sum(delta) = (-settleAmount) + (-interest) + (payout) = 0
        Account mainWallet = walletService.getMainWallet(userId);
        UUID depositAccId = deposit.getAccountId();

        String txnCode = "STL" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.TERM_DEPOSIT_SETTLE)
                .status(TransactionStatus.SUCCESS)
                .amount(payout)
                .fee(0L)
                .initiatorUserId(userId)
                .counterpartyUserId(null)
                .note(isEarly ? "Tất toán trước hạn sổ tiết kiệm" : "Tất toán sổ tiết kiệm đúng hạn")
                .idempotencyKey(idempotencyKey)
                .requestHash(requestHash)
                .completedAt(OffsetDateTime.now())
                .build();
        txn = transactionRepository.save(txn);

        List<PostEntry> entries = new ArrayList<>();
        entries.add(new PostEntry(depositAccId, LedgerDirection.DEBIT, settleAmount, -settleAmount));
        if (interest > 0) {
            entries.add(new PostEntry(SYS_INTEREST_EXPENSE_ACCOUNT_ID, LedgerDirection.DEBIT, interest, -interest));
        }
        entries.add(new PostEntry(mainWallet.getId(), LedgerDirection.CREDIT, payout, payout));

        ledgerService.executePosting(txn, entries);

        // Update deposit state
        deposit.setPrincipalRemaining(remainingAfter);
        deposit.setInterestPaidTotal(deposit.getInterestPaidTotal() + interest);

        if (remainingAfter == 0) {
            deposit.setStatus(DepositStatus.CLOSED);
            deposit.setClosedAt(OffsetDateTime.now());

            accountRepository.findById(depositAccId).ifPresent(acc -> {
                acc.setStatus(AccountStatus.CLOSED);
                accountRepository.save(acc);
            });
        }
        termDepositRepository.save(deposit);

        outboxPublisher.publish("SAVINGS_DEPOSIT_SETTLED", "TERM_DEPOSIT", deposit.getId().toString(), deposit);

        TermDepositSettleResponse response = TermDepositSettleResponse.builder()
                .transactionId(txn.getId())
                .transactionCode(txn.getCode())
                .depositId(deposit.getId())
                .principalSettled(settleAmount)
                .interestPaid(interest)
                .totalPayout(payout)
                .principalRemainingAfter(remainingAfter)
                .status(deposit.getStatus().name())
                .completedAt(txn.getCompletedAt())
                .build();

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            try {
                idempotencyService.complete(idempotencyKey, userId, 200, objectMapper.writeValueAsString(response));
            } catch (JsonProcessingException e) {
                // non-fatal
            }
        }

        return response;
    }

    private void validateDepositAmount(Long amount, TermProduct product) {
        if (amount == null || amount <= 0) {
            throw new AppException(ErrorCode.SAVINGS_AMOUNT_INVALID, "Số tiền gửi phải lớn hơn 0");
        }
        if (amount < product.getMinAmount()) {
            throw new AppException(ErrorCode.MIN_DEPOSIT_AMOUNT_NOT_MET, "Số tiền gửi tối thiểu là " + product.getMinAmount() + " VND");
        }
        if (amount > product.getMaxAmount()) {
            throw new AppException(ErrorCode.SAVINGS_AMOUNT_INVALID, "Số tiền gửi tối đa là " + product.getMaxAmount() + " VND");
        }
    }

    private void validateSettleAmount(TermDeposit deposit, long settleAmount) {
        if (settleAmount <= 0 || settleAmount > deposit.getPrincipalRemaining()) {
            throw new AppException(ErrorCode.SAVINGS_AMOUNT_INVALID, "Số tiền tất toán không hợp lệ");
        }
        long remaining = deposit.getPrincipalRemaining() - settleAmount;
        if (remaining > 0 && remaining < MIN_SAVINGS_AMOUNT) {
            throw new AppException(ErrorCode.SAVINGS_AMOUNT_INVALID, "Số dư còn lại phải từ " + MIN_SAVINGS_AMOUNT + " VND hoặc tất toán toàn bộ");
        }
    }

    public static long calculateInterest(long principal, BigDecimal annualRate, long days) {
        if (principal <= 0 || annualRate == null || days <= 0) {
            return 0L;
        }
        return BigDecimal.valueOf(principal)
                .multiply(annualRate)
                .multiply(BigDecimal.valueOf(days))
                .divide(BigDecimal.valueOf(365), 0, RoundingMode.FLOOR)
                .longValue();
    }

    private TermDepositResponse mapToResponse(TermDeposit deposit) {
        LocalDate today = LocalDate.now(VN_ZONE);
        LocalDate openDate = deposit.getOpenedAt().atZoneSameInstant(VN_ZONE).toLocalDate();
        long daysElapsed = Math.max(0, ChronoUnit.DAYS.between(openDate, today));
        boolean isEarly = today.isBefore(deposit.getMaturityDate());

        BigDecimal interimRate = isEarly ? deposit.getEarlyWithdrawRate() : deposit.getAnnualRate();
        long interimDays = isEarly ? daysElapsed : deposit.getTermDays();
        long interimInterest = calculateInterest(deposit.getPrincipalRemaining(), interimRate, interimDays);

        long expectedInterest = calculateInterest(deposit.getPrincipalInitial(), deposit.getAnnualRate(), deposit.getTermDays());

        String displayStatus;
        if (deposit.getStatus() == DepositStatus.CLOSED) {
            displayStatus = "Đã tất toán";
        } else if (isEarly) {
            displayStatus = "Đang gửi";
        } else {
            displayStatus = "Đến hạn";
        }

        return TermDepositResponse.builder()
                .id(deposit.getId())
                .userId(deposit.getUserId())
                .accountId(deposit.getAccountId())
                .productCode(deposit.getProductCode())
                .termDays(deposit.getTermDays())
                .annualRate(deposit.getAnnualRate())
                .earlyWithdrawRate(deposit.getEarlyWithdrawRate())
                .principalInitial(deposit.getPrincipalInitial())
                .principalRemaining(deposit.getPrincipalRemaining())
                .interestPaidTotal(deposit.getInterestPaidTotal())
                .openedAt(deposit.getOpenedAt())
                .maturityDate(deposit.getMaturityDate())
                .status(deposit.getStatus())
                .expectedInterest(expectedInterest)
                .interimInterestToday(interimInterest)
                .displayStatus(displayStatus)
                .openTransactionId(deposit.getOpenTransactionId())
                .closedAt(deposit.getClosedAt())
                .build();
    }
}
