package com.wallet.modules.savings;

import com.wallet.common.outbox.OutboxPublisher;
import com.wallet.modules.config.service.AppConfigService;
import com.wallet.modules.wallet.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.YearMonth;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class TailocInterestService {

    public static final UUID SYS_INTEREST_EXPENSE_ACCOUNT_ID = UUID.fromString("00000000-0000-0000-0000-000000000003");
    private static final ZoneId VN_ZONE = ZoneId.of("Asia/Ho_Chi_Minh");

    private final TailocAccountRepository tailocAccountRepository;
    private final TailocInterestDailyRepository tailocInterestDailyRepository;
    private final AccountRepository accountRepository;
    private final TransactionRepository transactionRepository;
    private final LedgerService ledgerService;
    private final AppConfigService appConfigService;
    private final OutboxPublisher outboxPublisher;

    public TailocInterestService(TailocAccountRepository tailocAccountRepository,
                                 TailocInterestDailyRepository tailocInterestDailyRepository,
                                 AccountRepository accountRepository,
                                 TransactionRepository transactionRepository,
                                 LedgerService ledgerService,
                                 AppConfigService appConfigService,
                                 OutboxPublisher outboxPublisher) {
        this.tailocAccountRepository = tailocAccountRepository;
        this.tailocInterestDailyRepository = tailocInterestDailyRepository;
        this.accountRepository = accountRepository;
        this.transactionRepository = transactionRepository;
        this.ledgerService = ledgerService;
        this.appConfigService = appConfigService;
        this.outboxPublisher = outboxPublisher;
    }

    @Transactional
    public int calculateDailyInterest(LocalDate accrualDate) {
        if (accrualDate == null) {
            accrualDate = LocalDate.now(VN_ZONE).minusDays(1);
        }

        BigDecimal annualRate = appConfigService.getBigDecimal("savings.tailoc.annual_rate", new BigDecimal("0.01000"));
        List<TailocAccount> accounts = tailocAccountRepository.findAllByStatusNot(TailocStatus.CLOSED);

        int processedCount = 0;
        for (TailocAccount tailoc : accounts) {
            Optional<TailocInterestDaily> existing = tailocInterestDailyRepository
                    .findByTailocAccountIdAndAccrualDate(tailoc.getId(), accrualDate);
            if (existing.isPresent()) {
                continue; // Idempotent check
            }

            Account acc = accountRepository.findById(tailoc.getAccountId()).orElse(null);
            if (acc == null || acc.getBalance() <= 0) {
                continue;
            }

            long eligibleBalance = acc.getBalance();
            BigDecimal bal = BigDecimal.valueOf(eligibleBalance);
            BigDecimal interest = bal.multiply(annualRate).divide(BigDecimal.valueOf(365), 6, RoundingMode.DOWN);

            TailocInterestDaily dailyRecord = TailocInterestDaily.builder()
                    .tailocAccountId(tailoc.getId())
                    .accrualDate(accrualDate)
                    .eligibleBalance(eligibleBalance)
                    .annualRate(annualRate)
                    .interest(interest)
                    .status(InterestStatus.ACCRUED)
                    .build();

            tailocInterestDailyRepository.save(dailyRecord);
            processedCount++;
        }

        return processedCount;
    }

    @Transactional
    public int creditMonthlyInterest(String targetMonth) {
        if (targetMonth == null || targetMonth.isBlank()) {
            targetMonth = YearMonth.now(VN_ZONE).minusMonths(1).toString();
        }

        YearMonth ym = YearMonth.parse(targetMonth);
        LocalDate startDate = ym.atDay(1);
        LocalDate endDate = ym.atEndOfMonth();

        List<TailocAccount> accounts = tailocAccountRepository.findAllByStatusNot(TailocStatus.CLOSED);
        int creditedAccounts = 0;

        for (TailocAccount tailoc : accounts) {
            List<TailocInterestDaily> accruedList = tailocInterestDailyRepository
                    .findAccruedByAccountIdAndDateRange(tailoc.getId(), startDate, endDate);

            if (accruedList.isEmpty()) {
                continue;
            }

            BigDecimal totalInterestBD = accruedList.stream()
                    .map(TailocInterestDaily::getInterest)
                    .reduce(BigDecimal.ZERO, BigDecimal::add);

            long interestPayout = totalInterestBD.setScale(0, RoundingMode.FLOOR).longValue();
            if (interestPayout <= 0) {
                continue;
            }

            // Create Transaction
            String txnCode = "INT" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
            Transaction txn = Transaction.builder()
                    .id(UUID.randomUUID())
                    .code(txnCode)
                    .type(TransactionType.TAILOC_INTEREST)
                    .status(TransactionStatus.SUCCESS)
                    .amount(interestPayout)
                    .fee(0L)
                    .initiatorUserId(null)
                    .counterpartyUserId(tailoc.getUserId())
                    .note("Cộng tiền lãi Ví Tài Lộc tháng " + targetMonth)
                    .completedAt(OffsetDateTime.now())
                    .build();
            txn = transactionRepository.save(txn);

            // Double-entry ledger: SYS_INTEREST_EXPENSE -interestPayout, TAILOC +interestPayout
            List<PostEntry> entries = List.of(
                    new PostEntry(SYS_INTEREST_EXPENSE_ACCOUNT_ID, LedgerDirection.DEBIT, interestPayout, -interestPayout),
                    new PostEntry(tailoc.getAccountId(), LedgerDirection.CREDIT, interestPayout, interestPayout)
            );
            ledgerService.executePosting(txn, entries);

            // Mark daily records as CREDITED
            for (TailocInterestDaily daily : accruedList) {
                daily.setStatus(InterestStatus.CREDITED);
                daily.setCreditedMonth(targetMonth);
                daily.setCreditTransactionId(txn.getId());
                tailocInterestDailyRepository.save(daily);
            }

            outboxPublisher.publish("TAILOC_INTEREST_CREDITED", "TAILOC_ACCOUNT", tailoc.getId().toString(), txn);
            creditedAccounts++;
        }

        return creditedAccounts;
    }
}
