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
import com.wallet.modules.transaction.dto.*;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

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
                           com.wallet.modules.expense.ExpenseClassificationService expenseClassificationService) {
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
    }

    @Transactional(readOnly = true)
    public TransferPreviewResponse preview(UUID senderId, TransferPreviewRequest req) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền chuyển phải lớn hơn 0");
        }

        String recipientPhone = req.recipientPhone() != null ? req.recipientPhone().trim().replaceAll("\\s+", "") : "";
        User receiver = userRepository.findByPhone(recipientPhone)
                .orElseThrow(() -> new AppException(ErrorCode.RECEIVER_NOT_FOUND));

        if (senderId.equals(receiver.getId())) {
            throw new AppException(ErrorCode.RECEIVER_IS_SELF);
        }

        if (!"ACTIVE".equalsIgnoreCase(receiver.getStatus())) {
            throw new AppException(ErrorCode.RECEIVER_NOT_FOUND, "Người nhận hiện không hoạt động");
        }

        Account senderWallet = walletService.getMainWallet(senderId);
        long fee = 0L;
        long totalAmount = req.amount() + fee;

        return TransferPreviewResponse.builder()
                .amount(req.amount())
                .fee(fee)
                .totalAmount(totalAmount)
                .availableBalance(senderWallet.getAvailableBalance())
                .receiverName(receiver.getFullName())
                .recipientPhone(receiver.getPhone())
                .build();
    }

    @Transactional
    public TransactionResponse transfer(UUID senderId, TransferRequest req, String idempotencyKey, String authToken) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền chuyển phải lớn hơn 0");
        }

        String recipientPhone = req.recipientPhone() != null ? req.recipientPhone().trim().replaceAll("\\s+", "") : "";
        String note = req.note() != null ? req.note().trim() : "";
        String requestHash = IdempotencyService.computeHash(senderId + ":" + recipientPhone + ":" + req.amount() + ":" + note);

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

        // 5. Lock 2 wallets in ascending order
        Account senderWallet = walletService.getMainWallet(senderId);
        Account receiverWallet = walletService.getMainWallet(receiver.getId());

        List<UUID> sortedWalletIds = Stream.of(senderWallet.getId(), receiverWallet.getId()).sorted().toList();
        accountRepository.findByIdsForUpdate(sortedWalletIds);

        // 6. Check available balance
        Account freshSenderWallet = accountRepository.findById(senderWallet.getId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));
        if (freshSenderWallet.getAvailableBalance() < req.amount()) {
            throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
        }

        // 7. Create Transaction
        String txnCode = "TRF" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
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
