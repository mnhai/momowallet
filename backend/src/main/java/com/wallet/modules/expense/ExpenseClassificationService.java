package com.wallet.modules.expense;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.expense.dto.ExpenseCategoryResponse;
import com.wallet.modules.wallet.Transaction;
import com.wallet.modules.wallet.TransactionRepository;
import com.wallet.modules.wallet.TransactionStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.UUID;

@Service
public class ExpenseClassificationService {

    private final TxnUserMetaRepository txnUserMetaRepository;
    private final ExpenseCategoryRepository expenseCategoryRepository;
    private final TransactionRepository transactionRepository;

    public ExpenseClassificationService(TxnUserMetaRepository txnUserMetaRepository,
                                        ExpenseCategoryRepository expenseCategoryRepository,
                                        TransactionRepository transactionRepository) {
        this.txnUserMetaRepository = txnUserMetaRepository;
        this.expenseCategoryRepository = expenseCategoryRepository;
        this.transactionRepository = transactionRepository;
    }

    @Transactional
    public ExpenseCategoryResponse assignCategory(UUID userId, UUID transactionId, UUID categoryId) {
        // 1. Transaction must exist
        Transaction txn = transactionRepository.findById(transactionId)
                .orElseThrow(() -> new AppException(ErrorCode.TXN_NOT_CATEGORIZABLE, "Không tìm thấy giao dịch"));

        // 2. Caller must be initiator or counterparty
        boolean isInitiator = userId != null && userId.equals(txn.getInitiatorUserId());
        boolean isCounterparty = userId != null && userId.equals(txn.getCounterpartyUserId());
        if (!isInitiator && !isCounterparty) {
            throw new AppException(ErrorCode.TXN_NOT_CATEGORIZABLE, "Bạn không có quyền phân loại giao dịch này");
        }

        // 3. Status must be SUCCESS
        if (txn.getStatus() != TransactionStatus.SUCCESS) {
            throw new AppException(ErrorCode.TXN_NOT_CATEGORIZABLE, "Chỉ được phân loại giao dịch ở trạng thái thành công");
        }

        // 4. Category must exist and be active
        ExpenseCategory category = expenseCategoryRepository.findByIdAndIsActiveTrue(categoryId)
                .orElseThrow(() -> new AppException(ErrorCode.CATEGORY_INVALID));

        // 5. Upsert txn_user_meta
        TxnUserMeta meta = txnUserMetaRepository.findByUserIdAndTransactionId(userId, transactionId)
                .orElse(TxnUserMeta.builder()
                        .id(UUID.randomUUID())
                        .userId(userId)
                        .transactionId(transactionId)
                        .createdAt(OffsetDateTime.now())
                        .build());

        meta.setCategoryId(category.getId());
        meta.setUpdatedAt(OffsetDateTime.now());
        txnUserMetaRepository.save(meta);

        return ExpenseCategoryResponse.from(category);
    }

    @Transactional(readOnly = true)
    public ExpenseCategoryResponse getCategoryForTransaction(UUID userId, UUID transactionId) {
        return txnUserMetaRepository.findByUserIdAndTransactionId(userId, transactionId)
                .flatMap(meta -> meta.getCategoryId() != null ? expenseCategoryRepository.findById(meta.getCategoryId()) : java.util.Optional.empty())
                .map(ExpenseCategoryResponse::from)
                .orElse(null);
    }
}
