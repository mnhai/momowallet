package com.wallet.modules.transaction;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.common.idempotency.IdempotencyRecord;
import com.wallet.common.idempotency.IdempotencyService;
import com.wallet.common.outbox.OutboxPublisher;
import com.wallet.modules.auth.OtpService;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.bnpl.*;
import com.wallet.modules.transaction.dto.*;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.*;
import jakarta.persistence.EntityManager;
import jakarta.persistence.LockModeType;
import jakarta.persistence.PersistenceContext;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;
import java.util.stream.Stream;

@Service
public class TransferService {

    private final UserRepository userRepository;
    private final WalletService walletService;
    private final AccountRepository accountRepository;
    private final TransactionRepository transactionRepository;
    private final LedgerService ledgerService;
    private final LimitService limitService;
    private final StepUpService stepUpService;
    private final IdempotencyService idempotencyService;
    private final OutboxPublisher outboxPublisher;
    private final ObjectMapper objectMapper;
    private final com.wallet.modules.expense.SpendingLimitEvaluator spendingLimitEvaluator;
    private final com.wallet.modules.expense.ExpenseClassificationService expenseClassificationService;
    private final BnplProfileRepository bnplProfileRepository;
    private final BnplDebtRepository bnplDebtRepository;

    @PersistenceContext
    private EntityManager entityManager;

    public TransferService(UserRepository userRepository,
                           WalletService walletService,
                           AccountRepository accountRepository,
                           TransactionRepository transactionRepository,
                           LedgerService ledgerService,
                           LimitService limitService,
                           StepUpService stepUpService,
                           IdempotencyService idempotencyService,
                           OutboxPublisher outboxPublisher,
                           ObjectMapper objectMapper,
                           com.wallet.modules.expense.SpendingLimitEvaluator spendingLimitEvaluator,
                           com.wallet.modules.expense.ExpenseClassificationService expenseClassificationService,
                           BnplProfileRepository bnplProfileRepository,
                           BnplDebtRepository bnplDebtRepository) {
        this.userRepository = userRepository;
        this.walletService = walletService;
        this.accountRepository = accountRepository;
        this.transactionRepository = transactionRepository;
        this.ledgerService = ledgerService;
        this.limitService = limitService;
        this.stepUpService = stepUpService;
        this.idempotencyService = idempotencyService;
        this.outboxPublisher = outboxPublisher;
        this.objectMapper = objectMapper;
        this.spendingLimitEvaluator = spendingLimitEvaluator;
        this.expenseClassificationService = expenseClassificationService;
        this.bnplProfileRepository = bnplProfileRepository;
        this.bnplDebtRepository = bnplDebtRepository;
    }

    private String resolveFundingSource(String raw) {
        if (raw == null || raw.isBlank()) {
            return "MAIN_WALLET";
        }
        String normalized = raw.trim().toUpperCase();
        if (!"MAIN_WALLET".equals(normalized) && !"BNPL".equals(normalized)) {
            throw new AppException(ErrorCode.VALIDATION_ERROR, "Nguồn tiền không hợp lệ");
        }
        return normalized;
    }

    @Transactional(readOnly = true)
    public TransferPreviewResponse preview(UUID senderId, TransferPreviewRequest req) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền chuyển phải lớn hơn 0");
        }

        String fundingSource = resolveFundingSource(req.fundingSource());
        String recipientPhone = req.recipientPhone() != null ? req.recipientPhone().trim().replaceAll("\\s+", "") : "";
        User receiver = userRepository.findByPhone(recipientPhone)
                .orElseThrow(() -> new AppException(ErrorCode.RECEIVER_NOT_FOUND));

        if (senderId.equals(receiver.getId())) {
            throw new AppException(ErrorCode.RECEIVER_IS_SELF);
        }

        if (!"ACTIVE".equalsIgnoreCase(receiver.getStatus())) {
            throw new AppException(ErrorCode.RECEIVER_NOT_FOUND, "Người nhận hiện không hoạt động");
        }

        long availableBalance;
        if ("BNPL".equals(fundingSource)) {
            BnplProfile profile = bnplProfileRepository.findByUserId(senderId)
                    .orElseThrow(() -> new AppException(ErrorCode.BNPL_PROFILE_NOT_FOUND, "Không tìm thấy hồ sơ Ví trả sau"));
            if (profile.getStatus() == BnplProfileStatus.RESTRICTED) {
                throw new AppException(ErrorCode.BNPL_RESTRICTED_OVERDUE, "Ví trả sau bị tạm khóa do có khoản nợ quá hạn");
            }
            if (profile.getStatus() != BnplProfileStatus.ACTIVE) {
                throw new AppException(ErrorCode.BNPL_NOT_ACTIVE, "Ví trả sau không ở trạng thái hoạt động");
            }
            availableBalance = profile.getAvailableLimit();
        } else {
            Account senderWallet = walletService.getMainWallet(senderId);
            availableBalance = senderWallet.getAvailableBalance();
        }

        long fee = 0L;
        long totalAmount = req.amount() + fee;

        return TransferPreviewResponse.builder()
                .amount(req.amount())
                .fee(fee)
                .totalAmount(totalAmount)
                .availableBalance(availableBalance)
                .receiverName(receiver.getFullName())
                .recipientPhone(receiver.getPhone())
                .build();
    }

    @Transactional
    public TransactionResponse transfer(UUID senderId, TransferRequest req, String idempotencyKey, String authToken) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền chuyển phải lớn hơn 0");
        }

        String fundingSource = resolveFundingSource(req.fundingSource());
        String recipientPhone = req.recipientPhone() != null ? req.recipientPhone().trim().replaceAll("\\s+", "") : "";
        String note = req.note() != null ? req.note().trim() : "";
        String requestHash = IdempotencyService.computeHash(senderId + ":" + recipientPhone + ":" + req.amount() + ":" + note + ":" + fundingSource);

        // 1. Idempotency claim
        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            Optional<IdempotencyRecord> cached = idempotencyService.claim(idempotencyKey, senderId, requestHash, 3600);
            if (cached.isPresent() && cached.get().getResponseBody() != null) {
                try {
                    return objectMapper.readValue(cached.get().getResponseBody(), TransactionResponse.class);
                } catch (JsonProcessingException e) {
                    throw new RuntimeException("Could not deserialize cached response", e);
                }
            }
        }

        // 2. Consume Auth Token
        stepUpService.consumeAuthToken(authToken, "TRANSFER", senderId.toString(), null);

        // 3. Check receiver exists and ACTIVE, not self
        User receiver = userRepository.findByPhone(recipientPhone)
                .orElseThrow(() -> new AppException(ErrorCode.RECEIVER_NOT_FOUND));

        if (senderId.equals(receiver.getId())) {
            throw new AppException(ErrorCode.RECEIVER_IS_SELF);
        }

        if (!"ACTIVE".equalsIgnoreCase(receiver.getStatus())) {
            throw new AppException(ErrorCode.RECEIVER_NOT_FOUND, "Người nhận hiện không hoạt động");
        }

        // 4. Limit check & reserve (BR-10)
        limitService.checkAndReserveLimit(senderId, "TRANSFER", req.amount());

        Account receiverWallet = walletService.getMainWallet(receiver.getId());
        Transaction txn;

        if ("BNPL".equals(fundingSource)) {
            // 5. Lock BNPL profile & validate
            BnplProfile profile = bnplProfileRepository.findByUserIdForUpdate(senderId)
                    .orElseThrow(() -> new AppException(ErrorCode.BNPL_PROFILE_NOT_FOUND, "Không tìm thấy hồ sơ Ví trả sau"));

            if (profile.getStatus() == BnplProfileStatus.RESTRICTED) {
                throw new AppException(ErrorCode.BNPL_RESTRICTED_OVERDUE, "Ví trả sau bị tạm khóa do có khoản nợ quá hạn");
            }
            if (profile.getStatus() != BnplProfileStatus.ACTIVE) {
                throw new AppException(ErrorCode.BNPL_NOT_ACTIVE, "Ví trả sau không ở trạng thái hoạt động");
            }
            if (req.amount() > profile.getAvailableLimit()) {
                throw new AppException(ErrorCode.BNPL_LIMIT_INSUFFICIENT, "Hạn mức khả dụng Ví trả sau không đủ để chuyển khoản");
            }

            // Deduct available limit
            profile.setAvailableLimit(profile.getAvailableLimit() - req.amount());
            bnplProfileRepository.save(profile);

            // 6. Create Transaction
            String txnCode = "TRF" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
            txn = Transaction.builder()
                    .id(UUID.randomUUID())
                    .code(txnCode)
                    .type(TransactionType.TRANSFER)
                    .status(TransactionStatus.SUCCESS)
                    .amount(req.amount())
                    .fee(0L)
                    .initiatorUserId(senderId)
                    .counterpartyUserId(receiver.getId())
                    .note(note.isEmpty() ? "Chuyển tiền nội bộ bằng Ví trả sau" : note)
                    .idempotencyKey(idempotencyKey)
                    .requestHash(requestHash)
                    .completedAt(OffsetDateTime.now())
                    .build();
            txn = transactionRepository.save(txn);

            // 7. Double-entry ledger posting: SYS_BNPL (-amount) -> Receiver MAIN_WALLET (+amount)
            // Refresh receiverWallet under pessimistic lock so concurrent credits never overwrite stale 1st-level cache
            Account lockedReceiver = accountRepository.findByIdForUpdate(receiverWallet.getId())
                    .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));
            entityManager.refresh(lockedReceiver, LockModeType.PESSIMISTIC_WRITE);
            List<PostEntry> entries = List.of(
                    new PostEntry(BnplService.SYS_BNPL_ACCOUNT_ID, LedgerDirection.DEBIT, req.amount(), -req.amount()),
                    new PostEntry(receiverWallet.getId(), LedgerDirection.CREDIT, req.amount(), req.amount())
            );
            ledgerService.executePosting(txn, entries);

            // 8. Create BNPL Debt
            LocalDate today = LocalDate.now();
            LocalDate dueDate = today.plusMonths(1).withDayOfMonth(Math.min(profile.getDueDay(), today.plusMonths(1).lengthOfMonth()));
            String billingCycle = String.format("%d-%02d", today.getYear(), today.getMonthValue());

            BnplDebt debt = BnplDebt.builder()
                    .profileId(profile.getId())
                    .userId(senderId)
                    .originalAmount(req.amount())
                    .remainingAmount(req.amount())
                    .feeAmount(0L)
                    .feePaid(0L)
                    .transactionId(txn.getId())
                    .serviceCode("INTERNAL_TRANSFER")
                    .billingCycle(billingCycle)
                    .dueDate(dueDate)
                    .status(BnplDebtStatus.ACTIVE)
                    .isOverdue(false)
                    .build();
            debt = bnplDebtRepository.save(debt);

            outboxPublisher.publish("BNPL_PAYMENT_COMPLETED", "BNPL_DEBT", debt.getId().toString(), debt);
        } else {
            // 5. Lock 2 wallets in ascending UUID order & refresh from DB to avoid stale 1st-level cache reads
            Account senderWallet = walletService.getMainWallet(senderId);

            List<UUID> sortedWalletIds = Stream.of(senderWallet.getId(), receiverWallet.getId()).distinct().sorted().toList();
            for (UUID walletId : sortedWalletIds) {
                Account locked = accountRepository.findByIdForUpdate(walletId)
                        .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));
                entityManager.refresh(locked, LockModeType.PESSIMISTIC_WRITE);
            }

            // 6. Check available balance on freshly locked sender wallet
            Account freshSenderWallet = accountRepository.findById(senderWallet.getId())
                    .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));
            if (freshSenderWallet.getAvailableBalance() < req.amount()) {
                throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
            }

            // 7. Create Transaction
            String txnCode = "TRF" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
            txn = Transaction.builder()
                    .id(UUID.randomUUID())
                    .code(txnCode)
                    .type(TransactionType.TRANSFER)
                    .status(TransactionStatus.SUCCESS)
                    .amount(req.amount())
                    .fee(0L)
                    .initiatorUserId(senderId)
                    .counterpartyUserId(receiver.getId())
                    .note(note)
                    .idempotencyKey(idempotencyKey)
                    .requestHash(requestHash)
                    .completedAt(OffsetDateTime.now())
                    .build();
            txn = transactionRepository.save(txn);

            // 8. Double-entry ledger posting: sum(delta) == 0
            List<PostEntry> entries = List.of(
                    new PostEntry(senderWallet.getId(), LedgerDirection.DEBIT, req.amount(), -req.amount()),
                    new PostEntry(receiverWallet.getId(), LedgerDirection.CREDIT, req.amount(), req.amount())
            );
            ledgerService.executePosting(txn, entries);
        }

        // 9. Outbox publish TXN_COMPLETED
        outboxPublisher.publish("TXN_COMPLETED", "TRANSACTION", txn.getId().toString(), txn);

        // 9.1. Assign category if specified during transfer (EXP-02)
        if (req.categoryId() != null) {
            try {
                expenseClassificationService.assignCategory(senderId, txn.getId(), req.categoryId());
            } catch (Exception e) {
                // Do not fail transaction if category assignment encounters non-critical error
            }
        }

        // 9.2. Evaluate spending limits for sender (EXP-04)
        spendingLimitEvaluator.evaluateLimitsForUser(senderId);

        // 10. Complete idempotency and build response
        CounterpartyInfo counterpartyInfo = CounterpartyInfo.builder()
                .name(receiver.getFullName())
                .phoneMasked(OtpService.maskDestination(receiver.getPhone()))
                .build();

        TransactionResponse response = TransactionResponse.builder()
                .id(txn.getId())
                .code(txn.getCode())
                .type(txn.getType())
                .status(txn.getStatus())
                .amount(txn.getAmount())
                .fee(txn.getFee())
                .totalAmount(txn.getAmount() + txn.getFee())
                .createdAt(txn.getCreatedAt())
                .completedAt(txn.getCompletedAt())
                .failureReason(txn.getFailureReason())
                .note(txn.getNote())
                .counterpartyInfo(counterpartyInfo)
                .build();

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            try {
                idempotencyService.complete(idempotencyKey, senderId, 200, objectMapper.writeValueAsString(response));
            } catch (JsonProcessingException e) {
                throw new RuntimeException("Could not serialize response for idempotency", e);
            }
        }

        return response;
    }
}
