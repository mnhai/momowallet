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
import com.wallet.modules.transaction.dto.TopupPreviewRequest;
import com.wallet.modules.transaction.dto.TopupPreviewResponse;
import com.wallet.modules.transaction.dto.TopupRequest;
import com.wallet.modules.transaction.dto.TransactionResponse;
import com.wallet.modules.wallet.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class TopupService {

    public static final UUID SYS_CASH_ACCOUNT_ID = UUID.fromString("00000000-0000-0000-0000-000000000001");

    private final BankLinkRepository bankLinkRepository;
    private final BankRepository bankRepository;
    private final WalletService walletService;
    private final AccountRepository accountRepository;
    private final TransactionRepository transactionRepository;
    private final LedgerService ledgerService;
    private final LimitService limitService;
    private final StepUpService stepUpService;
    private final BankGateway bankGateway;
    private final IdempotencyService idempotencyService;
    private final OutboxPublisher outboxPublisher;
    private final ObjectMapper objectMapper;

    public TopupService(BankLinkRepository bankLinkRepository,
                        BankRepository bankRepository,
                        WalletService walletService,
                        AccountRepository accountRepository,
                        TransactionRepository transactionRepository,
                        LedgerService ledgerService,
                        LimitService limitService,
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
        this.stepUpService = stepUpService;
        this.bankGateway = bankGateway;
        this.idempotencyService = idempotencyService;
        this.outboxPublisher = outboxPublisher;
        this.objectMapper = objectMapper;
    }

    @Transactional(readOnly = true)
    public TopupPreviewResponse preview(UUID userId, TopupPreviewRequest req) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền nạp phải lớn hơn 0");
        }

        BankLink bankLink = bankLinkRepository.findById(req.bankLinkId())
                .orElseThrow(() -> new AppException(ErrorCode.BANK_LINK_NOT_FOUND));

        if (!bankLink.getUserId().equals(userId) || bankLink.getStatus() != BankLinkStatus.ACTIVE) {
            throw new AppException(ErrorCode.BANK_LINK_NOT_FOUND, "Liên kết ngân hàng không tồn tại hoặc đã bị hủy");
        }

        Bank bank = bankRepository.findById(bankLink.getBankId()).orElse(null);
        long fee = 0L;
        long totalAmount = req.amount() + fee;

        return TopupPreviewResponse.builder()
                .amount(req.amount())
                .fee(fee)
                .totalAmount(totalAmount)
                .bankName(bank != null ? bank.getName() : null)
                .accountNumberMasked(bankLink.getAccountNumberMasked())
                .build();
    }

    @Transactional
    public TransactionResponse topup(UUID userId, TopupRequest req, String idempotencyKey, String authToken) {
        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền nạp phải lớn hơn 0");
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
        stepUpService.consumeAuthToken(authToken, "TOPUP", userId.toString(), null);

        // 3. Check Bank Link ACTIVE and belongs to user
        BankLink bankLink = bankLinkRepository.findById(req.bankLinkId())
                .orElseThrow(() -> new AppException(ErrorCode.BANK_LINK_NOT_FOUND));

        if (!bankLink.getUserId().equals(userId) || bankLink.getStatus() != BankLinkStatus.ACTIVE) {
            throw new AppException(ErrorCode.BANK_LINK_NOT_FOUND, "Liên kết ngân hàng không tồn tại hoặc đã bị hủy");
        }

        Bank bank = bankRepository.findById(bankLink.getBankId()).orElse(null);

        // 4. Limit check & reserve (BR-10)
        limitService.checkAndReserveLimit(userId, "TOPUP", req.amount());

        // 5. Create Transaction (PENDING)
        String txnCode = "TOP" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.TOPUP)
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

        // 6. Call BankGateway charge
        String bankRef = bankLink.getBankRef() != null ? bankLink.getBankRef() : "BANK-REF-" + bankLink.getId();
        BankGateway.BankTransferResult bankResult = bankGateway.charge(bankRef, req.amount(), txn.getCode());

        CounterpartyInfo counterpartyInfo = CounterpartyInfo.builder()
                .name(bankLink.getAccountHolderName())
                .bankName(bank != null ? bank.getName() : null)
                .accountNumberMasked(bankLink.getAccountNumberMasked())
                .build();

        // 7. If success: post ledger, outbox publish, complete idempotency
        if (bankResult.success()) {
            Account sysCash = accountRepository.findById(SYS_CASH_ACCOUNT_ID)
                    .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND, "Không tìm thấy tài khoản hệ thống SYS_CASH"));
            Account userWallet = walletService.getMainWallet(userId);

            List<PostEntry> entries = List.of(
                    new PostEntry(sysCash.getId(), LedgerDirection.DEBIT, req.amount(), -req.amount()),
                    new PostEntry(userWallet.getId(), LedgerDirection.CREDIT, req.amount(), req.amount())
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
                    .note(txn.getNote())
                    .failureReason(null)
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

        // 8. If fail
        if (!bankResult.timeout()) {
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
                    .counterpartyInfo(counterpartyInfo)
                    .build();
        }

        // 9. If timeout: keep PENDING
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
                .counterpartyInfo(counterpartyInfo)
                .build();
    }
}
