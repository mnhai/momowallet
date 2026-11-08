package com.wallet.modules.transaction;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.common.idempotency.IdempotencyRecord;
import com.wallet.common.idempotency.IdempotencyService;
import com.wallet.common.outbox.OutboxPublisher;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.bank.*;
import com.wallet.modules.transaction.dto.CounterpartyInfo;
import com.wallet.modules.transaction.dto.TransactionResponse;
import com.wallet.modules.transaction.dto.WithdrawalPreviewRequest;
import com.wallet.modules.transaction.dto.WithdrawalPreviewResponse;
import com.wallet.modules.transaction.dto.WithdrawalRequest;
import com.wallet.modules.wallet.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class WithdrawalService {

    public static final UUID SYS_CASH_ACCOUNT_ID = UUID.fromString("00000000-0000-0000-0000-000000000001");

    private final BankLinkRepository bankLinkRepository;
    private final BankRepository bankRepository;
    private final WalletService walletService;
    private final AccountRepository accountRepository;
    private final TransactionRepository transactionRepository;
    private final LedgerService ledgerService;
    private final LimitService limitService;
    private final HoldService holdService;
    private final StepUpService stepUpService;
    private final BankGateway bankGateway;
    private final IdempotencyService idempotencyService;
    private final OutboxPublisher outboxPublisher;
    private final ObjectMapper objectMapper;

    public WithdrawalService(BankLinkRepository bankLinkRepository,
                             BankRepository bankRepository,
                             WalletService walletService,
                             AccountRepository accountRepository,
                             TransactionRepository transactionRepository,
                             LedgerService ledgerService,
                             LimitService limitService,
                             HoldService holdService,
                             StepUpService stepUpService,
                             BankGateway bankGateway,
                             IdempotencyService idempotencyService,
                             OutboxPublisher outboxPublisher,
                             ObjectMapper objectMapper) {
        this.bankLinkRepository = bankLinkRepository;
        this.bankRepository = bankRepository;
        this.walletService = walletService;
        this.accountRepository = accountRepository;
        this.transactionRepository = transactionRepository;
        this.ledgerService = ledgerService;
        this.limitService = limitService;
        this.holdService = holdService;
        this.stepUpService = stepUpService;
        this.bankGateway = bankGateway;
        this.idempotencyService = idempotencyService;
        this.outboxPublisher = outboxPublisher;
        this.objectMapper = objectMapper;
    }

    @Transactional(readOnly = true)
    public WithdrawalPreviewResponse preview(UUID userId, WithdrawalPreviewRequest req) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền rút phải lớn hơn 0");
        }

        BankLink bankLink = bankLinkRepository.findById(req.bankLinkId())
                .orElseThrow(() -> new AppException(ErrorCode.BANK_LINK_NOT_FOUND));

        if (!bankLink.getUserId().equals(userId) || bankLink.getStatus() != BankLinkStatus.ACTIVE) {
            throw new AppException(ErrorCode.BANK_LINK_NOT_FOUND, "Liên kết ngân hàng không tồn tại hoặc đã bị hủy");
        }

        Bank bank = bankRepository.findById(bankLink.getBankId()).orElse(null);
        Account userWallet = walletService.getMainWallet(userId);

        long fee = 0L;
        long totalAmount = req.amount() + fee;
        long availableBalanceAfter = userWallet.getAvailableBalance() - totalAmount;

        return WithdrawalPreviewResponse.builder()
                .amount(req.amount())
                .fee(fee)
                .totalAmount(totalAmount)
                .availableBalanceAfter(availableBalanceAfter)
                .bankName(bank != null ? bank.getName() : null)
                .accountNumberMasked(bankLink.getAccountNumberMasked())
                .build();
    }

    @Transactional
    public TransactionResponse withdraw(UUID userId, WithdrawalRequest req, String idempotencyKey, String authToken) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền rút phải lớn hơn 0");
        }

        String requestHash = IdempotencyService.computeHash(userId + ":" + req.bankLinkId() + ":" + req.amount());

        // 1. Idempotency claim
        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            Optional<IdempotencyRecord> cached = idempotencyService.claim(idempotencyKey, userId, requestHash, 3600);
            if (cached.isPresent() && cached.get().getResponseBody() != null) {
                try {
                    return objectMapper.readValue(cached.get().getResponseBody(), TransactionResponse.class);
                } catch (JsonProcessingException e) {
                    throw new RuntimeException("Could not deserialize cached response", e);
                }
            }
        }

        // 2. Consume Auth Token
        stepUpService.consumeAuthToken(authToken, "WITHDRAW", userId.toString(), null);

        // 3. Check Bank Link ACTIVE
        BankLink bankLink = bankLinkRepository.findById(req.bankLinkId())
                .orElseThrow(() -> new AppException(ErrorCode.BANK_LINK_NOT_FOUND));

        if (!bankLink.getUserId().equals(userId) || bankLink.getStatus() != BankLinkStatus.ACTIVE) {
            throw new AppException(ErrorCode.BANK_LINK_NOT_FOUND, "Liên kết ngân hàng không tồn tại hoặc đã bị hủy");
        }

        Bank bank = bankRepository.findById(bankLink.getBankId()).orElse(null);

        // 4. Limit check & reserve (BR-10)
        limitService.checkAndReserveLimit(userId, "WITHDRAW", req.amount());

        // 5. Create Transaction (PENDING)
        String txnCode = "WTH" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.WITHDRAW)
                .status(TransactionStatus.PENDING)
                .amount(req.amount())
                .fee(0L)
                .initiatorUserId(userId)
                .bankLinkId(bankLink.getId())
                .pendingSince(OffsetDateTime.now())
                .idempotencyKey(idempotencyKey)
                .requestHash(requestHash)
                .build();
        txn = transactionRepository.save(txn);

        // 6. Create Hold
        Account userWallet = walletService.getMainWallet(userId);
        holdService.createHold(userWallet.getId(), txn.getId(), req.amount());

        // 7. Call BankGateway payout
        String bankRef = bankLink.getBankRef() != null ? bankLink.getBankRef() : "BANK-REF-" + bankLink.getId();
        BankGateway.BankTransferResult bankResult = bankGateway.payout(bankRef, req.amount(), txn.getCode());

        CounterpartyInfo counterpartyInfo = CounterpartyInfo.builder()
                .name(bankLink.getAccountHolderName())
                .bankName(bank != null ? bank.getName() : null)
                .accountNumberMasked(bankLink.getAccountNumberMasked())
                .build();

        // 8. If success: capture hold, post ledger, outbox publish, complete idempotency
        if (bankResult.success()) {
            holdService.captureHold(txn.getId());

            Account sysCash = accountRepository.findById(SYS_CASH_ACCOUNT_ID)
                    .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND, "Không tìm thấy tài khoản hệ thống SYS_CASH"));

            List<PostEntry> entries = List.of(
                    new PostEntry(userWallet.getId(), LedgerDirection.DEBIT, req.amount(), -req.amount()),
                    new PostEntry(sysCash.getId(), LedgerDirection.CREDIT, req.amount(), req.amount())
            );
            ledgerService.executePosting(txn, entries);

            txn.setStatus(TransactionStatus.SUCCESS);
            txn.setCompletedAt(OffsetDateTime.now());
            txn.setExternalRef(bankResult.externalRef());
            txn = transactionRepository.save(txn);

            outboxPublisher.publish("TXN_COMPLETED", "TRANSACTION", txn.getId().toString(), txn);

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
                    .failureReason(null)
                    .note(txn.getNote())
                    .counterpartyInfo(counterpartyInfo)
                    .build();

            if (idempotencyKey != null && !idempotencyKey.isBlank()) {
                try {
                    idempotencyService.complete(idempotencyKey, userId, 200, objectMapper.writeValueAsString(response));
                } catch (JsonProcessingException e) {
                    throw new RuntimeException("Could not serialize response for idempotency", e);
                }
            }

            return response;
        }

        // 9. If fail: release hold, update txn FAILED
        if (!bankResult.timeout()) {
            holdService.releaseHold(txn.getId());

            txn.setStatus(TransactionStatus.FAILED);
            txn.setFailureReason(bankResult.message());
            txn.setCompletedAt(OffsetDateTime.now());
            txn = transactionRepository.save(txn);

            return TransactionResponse.builder()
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
        }

        // 10. If timeout: keep PENDING and hold ACTIVE
        txn.setFailureReason(bankResult.message());
        txn = transactionRepository.save(txn);

        return TransactionResponse.builder()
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
    }
}
