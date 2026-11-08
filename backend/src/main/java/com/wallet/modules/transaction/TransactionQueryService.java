package com.wallet.modules.transaction;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.OtpService;
import com.wallet.modules.bank.Bank;
import com.wallet.modules.bank.BankLink;
import com.wallet.modules.bank.BankLinkRepository;
import com.wallet.modules.bank.BankRepository;
import com.wallet.modules.transaction.dto.CounterpartyInfo;
import com.wallet.modules.transaction.dto.RecipientLookupResponse;
import com.wallet.modules.transaction.dto.TransactionResponse;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.Transaction;
import com.wallet.modules.wallet.TransactionRepository;
import com.wallet.modules.wallet.TransactionType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

@Service
@Transactional(readOnly = true)
public class TransactionQueryService {

    private final UserRepository userRepository;
    private final TransactionRepository transactionRepository;
    private final BankLinkRepository bankLinkRepository;
    private final BankRepository bankRepository;

    public TransactionQueryService(UserRepository userRepository,
                                   TransactionRepository transactionRepository,
                                   BankLinkRepository bankLinkRepository,
                                   BankRepository bankRepository) {
        this.userRepository = userRepository;
        this.transactionRepository = transactionRepository;
        this.bankLinkRepository = bankLinkRepository;
        this.bankRepository = bankRepository;
    }

    public RecipientLookupResponse lookupRecipient(UUID currentUserId, String phone) {
        if (phone == null || phone.isBlank()) {
            throw new AppException(ErrorCode.VALIDATION_ERROR, "Số điện thoại không được để trống");
        }

        String normalizedPhone = phone.trim().replaceAll("\\s+", "");

        User currentUser = userRepository.findById(currentUserId)
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND, "Không tìm thấy người dùng hiện tại"));

        if (currentUser.getPhone().equals(normalizedPhone)) {
            throw new AppException(ErrorCode.RECEIVER_IS_SELF);
        }

        User receiver = userRepository.findByPhone(normalizedPhone)
                .orElseThrow(() -> new AppException(ErrorCode.RECEIVER_NOT_FOUND));

        if (receiver.getId().equals(currentUserId)) {
            throw new AppException(ErrorCode.RECEIVER_IS_SELF);
        }

        if (!"ACTIVE".equalsIgnoreCase(receiver.getStatus())) {
            throw new AppException(ErrorCode.RECEIVER_NOT_FOUND, "Người nhận hiện không hoạt động");
        }

        return RecipientLookupResponse.builder()
                .recipientId(receiver.getId())
                .fullName(receiver.getFullName())
                .phoneMasked(OtpService.maskDestination(receiver.getPhone()))
                .build();
    }

    public TransactionResponse getTransactionByCode(UUID currentUserId, String code) {
        Transaction txn = transactionRepository.findByCode(code)
                .orElseThrow(() -> new AppException(ErrorCode.TXN_NOT_FOUND));

        boolean isInitiator = currentUserId.equals(txn.getInitiatorUserId());
        boolean isCounterparty = currentUserId.equals(txn.getCounterpartyUserId());
        if (!isInitiator && !isCounterparty) {
            throw new AppException(ErrorCode.FORBIDDEN, "Bạn không có quyền truy cập thông tin giao dịch này");
        }

        return toTransactionResponse(currentUserId, txn);
    }

    public Page<TransactionResponse> getUserTransactions(UUID currentUserId, Pageable pageable) {
        Page<Transaction> page = transactionRepository
                .findByInitiatorUserIdOrCounterpartyUserIdOrderByCreatedAtDesc(currentUserId, currentUserId, pageable);
        return page.map(txn -> toTransactionResponse(currentUserId, txn));
    }

    public TransactionResponse toTransactionResponse(UUID currentUserId, Transaction txn) {
        CounterpartyInfo counterpartyInfo = buildCounterpartyInfo(currentUserId, txn);
        long fee = txn.getFee() != null ? txn.getFee() : 0L;
        long amount = txn.getAmount() != null ? txn.getAmount() : 0L;

        return TransactionResponse.builder()
                .id(txn.getId())
                .code(txn.getCode())
                .type(txn.getType())
                .status(txn.getStatus())
                .amount(amount)
                .fee(fee)
                .totalAmount(amount + fee)
                .createdAt(txn.getCreatedAt())
                .completedAt(txn.getCompletedAt())
                .failureReason(txn.getFailureReason())
                .note(txn.getNote())
                .counterpartyInfo(counterpartyInfo)
                .build();
    }

    private CounterpartyInfo buildCounterpartyInfo(UUID currentUserId, Transaction txn) {
        if (txn.getType() == TransactionType.TRANSFER) {
            boolean isInitiator = currentUserId != null && currentUserId.equals(txn.getInitiatorUserId());
            UUID targetUserId = isInitiator ? txn.getCounterpartyUserId() : txn.getInitiatorUserId();
            if (targetUserId != null) {
                User targetUser = userRepository.findById(targetUserId).orElse(null);
                if (targetUser != null) {
                    return CounterpartyInfo.builder()
                            .name(targetUser.getFullName())
                            .phoneMasked(OtpService.maskDestination(targetUser.getPhone()))
                            .build();
                }
            }
            return null;
        }

        if (txn.getBankLinkId() != null) {
            BankLink bankLink = bankLinkRepository.findById(txn.getBankLinkId()).orElse(null);
            if (bankLink != null) {
                Bank bank = bankRepository.findById(bankLink.getBankId()).orElse(null);
                return CounterpartyInfo.builder()
                        .name(bankLink.getAccountHolderName())
                        .bankName(bank != null ? bank.getName() : null)
                        .accountNumberMasked(bankLink.getAccountNumberMasked())
                        .build();
            }
        }

        return null;
    }
}
