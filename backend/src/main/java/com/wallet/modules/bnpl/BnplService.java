package com.wallet.modules.bnpl;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.common.idempotency.IdempotencyRecord;
import com.wallet.common.idempotency.IdempotencyService;
import com.wallet.common.outbox.OutboxPublisher;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.config.service.AppConfigService;
import com.wallet.modules.bnpl.dto.*;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.*;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class BnplService {

    public static final UUID SYS_CASH_ACCOUNT_ID = UUID.fromString("00000000-0000-0000-0000-000000000001");
    public static final UUID SYS_BNPL_ACCOUNT_ID = UUID.fromString("00000000-0000-0000-0000-000000000002");

    private final BnplProfileRepository bnplProfileRepository;
    private final PaymentServiceRepository paymentServiceRepository;
    private final BnplDebtRepository bnplDebtRepository;
    private final BnplRepaymentQuoteRepository bnplRepaymentQuoteRepository;
    private final BnplRepaymentRepository bnplRepaymentRepository;
    private final BnplRepaymentAllocationRepository bnplRepaymentAllocationRepository;
    private final UserRepository userRepository;
    private final WalletService walletService;
    private final AccountRepository accountRepository;
    private final TransactionRepository transactionRepository;
    private final LedgerService ledgerService;
    private final AppConfigService appConfigService;
    private final StepUpService stepUpService;
    private final IdempotencyService idempotencyService;
    private final OutboxPublisher outboxPublisher;
    private final ObjectMapper objectMapper;

    public BnplService(BnplProfileRepository bnplProfileRepository,
                       PaymentServiceRepository paymentServiceRepository,
                       BnplDebtRepository bnplDebtRepository,
                       BnplRepaymentQuoteRepository bnplRepaymentQuoteRepository,
                       BnplRepaymentRepository bnplRepaymentRepository,
                       BnplRepaymentAllocationRepository bnplRepaymentAllocationRepository,
                       UserRepository userRepository,
                       WalletService walletService,
                       AccountRepository accountRepository,
                       TransactionRepository transactionRepository,
                       LedgerService ledgerService,
                       AppConfigService appConfigService,
                       StepUpService stepUpService,
                       IdempotencyService idempotencyService,
                       OutboxPublisher outboxPublisher,
                       ObjectMapper objectMapper) {
        this.bnplProfileRepository = bnplProfileRepository;
        this.paymentServiceRepository = paymentServiceRepository;
        this.bnplDebtRepository = bnplDebtRepository;
        this.bnplRepaymentQuoteRepository = bnplRepaymentQuoteRepository;
        this.bnplRepaymentRepository = bnplRepaymentRepository;
        this.bnplRepaymentAllocationRepository = bnplRepaymentAllocationRepository;
        this.userRepository = userRepository;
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
    public BnplProfileResponse register(UUID userId, BnplRegisterRequest req) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND));

        if (!"VERIFIED".equalsIgnoreCase(user.getEkycStatus())) {
            throw new AppException(ErrorCode.EKYC_REQUIRED, "Yêu cầu hoàn tất định danh điện tử eKYC để đăng ký Ví trả sau");
        }

        Optional<BnplProfile> existingOpt = bnplProfileRepository.findByUserId(userId);
        if (existingOpt.isPresent()) {
            BnplProfile existing = existingOpt.get();
            if (existing.getStatus() != BnplProfileStatus.REJECTED && existing.getStatus() != BnplProfileStatus.CLOSED) {
                throw new AppException(ErrorCode.BNPL_ALREADY_REGISTERED, "Bạn đã đăng ký hồ sơ Ví trả sau");
            }
        }

        String termsVer = (req != null && req.termsVersion() != null && !req.termsVersion().isBlank())
                ? req.termsVersion()
                : "1.0";

        BnplProfile profile = BnplProfile.builder()
                .userId(userId)
                .creditLimit(2000000L)
                .availableLimit(2000000L)
                .status(BnplProfileStatus.ACTIVE)
                .billingDay(1)
                .dueDay(10)
                .termsVersion(termsVer)
                .termsAcceptedAt(OffsetDateTime.now())
                .build();

        BnplProfile saved = bnplProfileRepository.save(profile);
        outboxPublisher.publish("BNPL_PROFILE_REGISTERED", "BNPL_PROFILE", saved.getId().toString(), saved);
        return toProfileResponse(saved);
    }

    @Transactional(readOnly = true)
    public BnplProfileResponse getProfile(UUID userId) {
        BnplProfile profile = bnplProfileRepository.findByUserId(userId)
                .orElseThrow(() -> new AppException(ErrorCode.BNPL_PROFILE_NOT_FOUND, "Không tìm thấy hồ sơ Ví trả sau"));
        return toProfileResponse(profile);
    }

    @Transactional(readOnly = true)
    public List<PaymentServiceResponse> getServices() {
        return paymentServiceRepository.findByIsActiveTrueAndBnplSupportedTrue()
                .stream()
                .map(this::toServiceResponse)
                .toList();
    }

    @Transactional
    public BnplDebtResponse payService(UUID userId, BnplPayServiceRequest req, String authToken, String idempotencyKey) {
        String requestHash = IdempotencyService.computeHash(userId + ":BNPL_PAY:" + req.serviceCode() + ":" + req.amount());

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            Optional<IdempotencyRecord> cached = idempotencyService.claim(idempotencyKey, userId, requestHash, 3600);
            if (cached.isPresent() && cached.get().getResponseBody() != null) {
                try {
                    return objectMapper.readValue(cached.get().getResponseBody(), BnplDebtResponse.class);
                } catch (JsonProcessingException e) {
                    throw new RuntimeException("Could not deserialize cached response", e);
                }
            }
        }

        if (authToken != null && !authToken.isBlank()) {
            stepUpService.consumeAuthToken(authToken, "BNPL_PAYMENT", userId.toString(), null);
        }

        if (req.amount() == null || req.amount() <= 0) {
            throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền thanh toán phải lớn hơn 0");
        }

        PaymentService service = paymentServiceRepository.findByCode(req.serviceCode())
                .orElseThrow(() -> new AppException(ErrorCode.BNPL_SERVICE_UNSUPPORTED, "Dịch vụ không tồn tại"));

        if (!service.isActive() || !service.isBnplSupported()) {
            throw new AppException(ErrorCode.BNPL_SERVICE_UNSUPPORTED, "Dịch vụ không hỗ trợ thanh toán qua Ví trả sau");
        }

        BnplProfile profile = bnplProfileRepository.findByUserIdForUpdate(userId)
                .orElseThrow(() -> new AppException(ErrorCode.BNPL_PROFILE_NOT_FOUND, "Không tìm thấy hồ sơ Ví trả sau"));

        if (profile.getStatus() == BnplProfileStatus.RESTRICTED) {
            throw new AppException(ErrorCode.BNPL_RESTRICTED_OVERDUE, "Ví trả sau bị tạm khóa do có khoản nợ quá hạn");
        }
        if (profile.getStatus() != BnplProfileStatus.ACTIVE) {
            throw new AppException(ErrorCode.BNPL_NOT_ACTIVE, "Ví trả sau không ở trạng thái hoạt động");
        }

        if (req.amount() > profile.getAvailableLimit()) {
            throw new AppException(ErrorCode.BNPL_LIMIT_INSUFFICIENT, "Hạn mức khả dụng Ví trả sau không đủ để thanh toán");
        }

        // Deduct available limit
        profile.setAvailableLimit(profile.getAvailableLimit() - req.amount());
        bnplProfileRepository.save(profile);

        // Double-entry ledger: SYS_BNPL (-amount) [DEBIT], SYS_CASH (+amount) [CREDIT], sum(delta) == 0
        String txnCode = "BNPL" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.BNPL_PAYMENT)
                .status(TransactionStatus.SUCCESS)
                .amount(req.amount())
                .fee(0L)
                .initiatorUserId(userId)
                .counterpartyUserId(null)
                .note("Thanh toán dịch vụ " + service.getName() + " qua Ví trả sau")
                .idempotencyKey(idempotencyKey)
                .requestHash(requestHash)
                .completedAt(OffsetDateTime.now())
                .build();
        txn = transactionRepository.save(txn);

        List<PostEntry> entries = List.of(
                new PostEntry(SYS_BNPL_ACCOUNT_ID, LedgerDirection.DEBIT, req.amount(), -req.amount()),
                new PostEntry(SYS_CASH_ACCOUNT_ID, LedgerDirection.CREDIT, req.amount(), req.amount())
        );
        ledgerService.executePosting(txn, entries);

        // Calculate due date (10th of next month)
        LocalDate today = LocalDate.now();
        LocalDate dueDate = today.plusMonths(1).withDayOfMonth(Math.min(profile.getDueDay(), today.plusMonths(1).lengthOfMonth()));
        String billingCycle = String.format("%d-%02d", today.getYear(), today.getMonthValue());

        BnplDebt debt = BnplDebt.builder()
                .profileId(profile.getId())
                .userId(userId)
                .originalAmount(req.amount())
                .remainingAmount(req.amount())
                .feeAmount(0L)
                .feePaid(0L)
                .transactionId(txn.getId())
                .serviceCode(service.getCode())
                .billingCycle(billingCycle)
                .dueDate(dueDate)
                .status(BnplDebtStatus.ACTIVE)
                .isOverdue(false)
                .build();
        debt = bnplDebtRepository.save(debt);

        outboxPublisher.publish("BNPL_PAYMENT_COMPLETED", "BNPL_DEBT", debt.getId().toString(), debt);

        BnplDebtResponse response = toDebtResponse(debt);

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
    public List<BnplDebtResponse> getDebts(UUID userId) {
        return bnplDebtRepository.findByUserIdOrderByDueDateAsc(userId)
                .stream()
                .map(this::toDebtResponse)
                .toList();
    }

    @Transactional
    public BnplQuoteResponse createRepaymentQuote(UUID userId, BnplQuoteRequest req) {
        BnplProfile profile = bnplProfileRepository.findByUserId(userId)
                .orElseThrow(() -> new AppException(ErrorCode.BNPL_PROFILE_NOT_FOUND, "Không tìm thấy hồ sơ Ví trả sau"));

        List<BnplDebt> openDebts = bnplDebtRepository.findByProfileIdAndStatusInOrderByDueDateAsc(
                profile.getId(), List.of(BnplDebtStatus.ACTIVE, BnplDebtStatus.OVERDUE));

        openDebts = openDebts.stream()
                .filter(d -> d.getRemainingAmount() > 0 || (d.getFeeAmount() - d.getFeePaid()) > 0)
                .toList();

        if (openDebts.isEmpty()) {
            throw new AppException(ErrorCode.BNPL_NO_DEBT, "Không có dư nợ cần thanh toán");
        }

        LocalDate today = LocalDate.now();
        boolean hasOverdue = openDebts.stream().anyMatch(d ->
                d.getStatus() == BnplDebtStatus.OVERDUE || d.isOverdue() || d.getDueDate().isBefore(today));

        if (hasOverdue && req.method() == RepaymentMethod.PARTIAL) {
            throw new AppException(ErrorCode.BNPL_PARTIAL_NOT_ALLOWED_AFTER_DUE,
                    "Không cho phép thanh toán một phần khi đang có khoản nợ quá hạn");
        }

        long totalOutstanding = openDebts.stream()
                .mapToLong(d -> d.getRemainingAmount() + Math.max(0, d.getFeeAmount() - d.getFeePaid()))
                .sum();

        long requestedAmount;
        long actualAmount;

        if (req.method() == RepaymentMethod.FULL) {
            requestedAmount = totalOutstanding;
            actualAmount = totalOutstanding;
        } else if (req.method() == RepaymentMethod.DUE) {
            long dueSum = openDebts.stream()
                    .filter(d -> d.getStatus() == BnplDebtStatus.OVERDUE || d.isOverdue() || !d.getDueDate().isAfter(today))
                    .mapToLong(d -> d.getRemainingAmount() + Math.max(0, d.getFeeAmount() - d.getFeePaid()))
                    .sum();
            if (dueSum == 0) {
                // If no debt is overdue or due today, due amount equals first due debt
                dueSum = openDebts.stream().findFirst()
                        .map(d -> d.getRemainingAmount() + Math.max(0, d.getFeeAmount() - d.getFeePaid()))
                        .orElse(0L);
            }
            requestedAmount = dueSum;
            actualAmount = dueSum;
        } else { // PARTIAL
            if (req.amount() == null || req.amount() <= 0) {
                throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền thanh toán phải lớn hơn 0");
            }
            long minRepay = appConfigService.getLong("bnpl.repayment.min_amount", 50000L);
            if (req.amount() < minRepay) {
                throw new AppException(ErrorCode.AMOUNT_INVALID, "Số tiền trả nợ tối thiểu là " + minRepay + " VND");
            }
            requestedAmount = req.amount();
            actualAmount = Math.min(requestedAmount, totalOutstanding);
        }

        String debtsHash = calculateDebtsHash(openDebts);
        List<BnplAllocationPreviewResponse> allocations = previewWaterfall(openDebts, actualAmount, today);

        BnplRepaymentQuote quote = BnplRepaymentQuote.builder()
                .profileId(profile.getId())
                .userId(userId)
                .method(req.method())
                .requestedAmount(requestedAmount)
                .actualAmount(actualAmount)
                .debtsHash(debtsHash)
                .status(BnplQuoteStatus.PENDING)
                .expiresAt(OffsetDateTime.now().plusMinutes(15))
                .build();
        quote = bnplRepaymentQuoteRepository.save(quote);

        return BnplQuoteResponse.builder()
                .quoteId(quote.getId())
                .method(quote.getMethod())
                .requestedAmount(requestedAmount)
                .actualAmount(actualAmount)
                .debtsHash(debtsHash)
                .expiresAt(quote.getExpiresAt())
                .allocations(allocations)
                .build();
    }

    @Transactional
    public BnplRepaymentResponse executeRepayment(UUID userId, BnplRepaymentRequest req, String authToken, String idempotencyKey) {
        BnplRepaymentQuote quote = bnplRepaymentQuoteRepository.findByIdAndUserId(req.quoteId(), userId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Không tìm thấy báo giá trả nợ"));

        if (quote.getStatus() == BnplQuoteStatus.CONSUMED) {
            throw new AppException(ErrorCode.BNPL_QUOTE_CONSUMED, "Báo giá thanh toán nợ đã được sử dụng");
        }
        if (quote.getStatus() == BnplQuoteStatus.EXPIRED || quote.getExpiresAt().isBefore(OffsetDateTime.now())) {
            quote.setStatus(BnplQuoteStatus.EXPIRED);
            bnplRepaymentQuoteRepository.save(quote);
            throw new AppException(ErrorCode.BNPL_QUOTE_EXPIRED, "Báo giá thanh toán nợ đã hết hạn");
        }

        BnplProfile profile = bnplProfileRepository.findByUserIdForUpdate(userId)
                .orElseThrow(() -> new AppException(ErrorCode.BNPL_PROFILE_NOT_FOUND, "Không tìm thấy hồ sơ Ví trả sau"));

        List<BnplDebt> currentDebts = bnplDebtRepository.findByProfileIdAndStatusInOrderByDueDateAsc(
                profile.getId(), List.of(BnplDebtStatus.ACTIVE, BnplDebtStatus.OVERDUE));

        currentDebts = currentDebts.stream()
                .filter(d -> d.getRemainingAmount() > 0 || (d.getFeeAmount() - d.getFeePaid()) > 0)
                .toList();

        String currentDebtsHash = calculateDebtsHash(currentDebts);
        if (!currentDebtsHash.equals(quote.getDebtsHash())) {
            quote.setStatus(BnplQuoteStatus.EXPIRED);
            bnplRepaymentQuoteRepository.save(quote);
            throw new AppException(ErrorCode.BNPL_AMOUNT_CHANGED, "Dư nợ đã thay đổi so với báo giá ban đầu, vui lòng xác nhận lại");
        }

        // Deduct from User's MAIN_WALLET
        Account mainWallet = walletService.getMainWallet(userId);
        Account lockedMain = accountRepository.findByIdForUpdate(mainWallet.getId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND, "Không tìm thấy ví chính"));

        if (lockedMain.getAvailableBalance() < quote.getActualAmount()) {
            throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
        }

        // Double-entry ledger: MAIN_WALLET (-actualAmount) [DEBIT], SYS_BNPL (+actualAmount) [CREDIT], sum(delta) == 0
        String txnCode = "REP" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.BNPL_REPAYMENT)
                .status(TransactionStatus.SUCCESS)
                .amount(quote.getActualAmount())
                .fee(0L)
                .initiatorUserId(userId)
                .counterpartyUserId(null)
                .note("Thanh toán dư nợ Ví trả sau")
                .idempotencyKey(idempotencyKey)
                .completedAt(OffsetDateTime.now())
                .build();
        txn = transactionRepository.save(txn);

        List<PostEntry> entries = List.of(
                new PostEntry(lockedMain.getId(), LedgerDirection.DEBIT, quote.getActualAmount(), -quote.getActualAmount()),
                new PostEntry(SYS_BNPL_ACCOUNT_ID, LedgerDirection.CREDIT, quote.getActualAmount(), quote.getActualAmount())
        );
        ledgerService.executePosting(txn, entries);

        // Perform Waterfall Allocation
        LocalDate today = LocalDate.now();
        List<WaterfallPlan> plans = computeWaterfallPlans(currentDebts, quote.getActualAmount(), today);

        BnplRepayment repayment = BnplRepayment.builder()
                .profileId(profile.getId())
                .userId(userId)
                .quoteId(quote.getId())
                .amount(quote.getActualAmount())
                .sourceType("WALLET")
                .transactionId(txn.getId())
                .build();
        repayment = bnplRepaymentRepository.save(repayment);

        long totalPrincipalPaid = 0L;
        List<BnplAllocationPreviewResponse> allocationResponses = new ArrayList<>();
        int orderNo = 1;

        for (WaterfallPlan plan : plans) {
            BnplDebt debt = plan.debt;
            long pPaid = plan.principalPaid;
            long fPaid = plan.feePaid;

            debt.setRemainingAmount(debt.getRemainingAmount() - pPaid);
            debt.setFeePaid(debt.getFeePaid() + fPaid);

            if (debt.getRemainingAmount() == 0 && (debt.getFeeAmount() - debt.getFeePaid()) == 0) {
                debt.setStatus(BnplDebtStatus.PAID);
                debt.setPaidAt(OffsetDateTime.now());
                debt.setOverdue(false);
            }
            bnplDebtRepository.save(debt);

            BnplRepaymentAllocation alloc = BnplRepaymentAllocation.builder()
                    .repaymentId(repayment.getId())
                    .debtId(debt.getId())
                    .orderNo(orderNo++)
                    .principalPaid(pPaid)
                    .feePaid(fPaid)
                    .build();
            bnplRepaymentAllocationRepository.save(alloc);

            totalPrincipalPaid += pPaid;

            allocationResponses.add(BnplAllocationPreviewResponse.builder()
                    .debtId(debt.getId())
                    .serviceCode(debt.getServiceCode())
                    .dueDate(debt.getDueDate())
                    .principalPaid(pPaid)
                    .feePaid(fPaid)
                    .totalPaid(pPaid + fPaid)
                    .build());
        }

        // Restore available limit
        profile.setAvailableLimit(Math.min(profile.getCreditLimit(), profile.getAvailableLimit() + totalPrincipalPaid));

        // Unlock profile from RESTRICTED to ACTIVE if no more overdue debts
        long overdueCount = bnplDebtRepository.countByProfileIdAndStatus(profile.getId(), BnplDebtStatus.OVERDUE);
        if (overdueCount == 0) {
            // Also check if any debt is past dueDate
            boolean anyOverdueLeft = bnplDebtRepository.findByProfileIdAndStatusInOrderByDueDateAsc(
                            profile.getId(), List.of(BnplDebtStatus.ACTIVE, BnplDebtStatus.OVERDUE))
                    .stream()
                    .anyMatch(d -> (d.getStatus() == BnplDebtStatus.OVERDUE || d.isOverdue() || d.getDueDate().isBefore(today))
                            && (d.getRemainingAmount() > 0 || (d.getFeeAmount() - d.getFeePaid()) > 0));

            if (!anyOverdueLeft && profile.getStatus() == BnplProfileStatus.RESTRICTED) {
                profile.setStatus(BnplProfileStatus.ACTIVE);
                profile.setRestrictedSince(null);
            }
        }
        bnplProfileRepository.save(profile);

        // Mark quote CONSUMED
        quote.setStatus(BnplQuoteStatus.CONSUMED);
        bnplRepaymentQuoteRepository.save(quote);

        outboxPublisher.publish("BNPL_REPAYMENT_COMPLETED", "BNPL_REPAYMENT", repayment.getId().toString(), repayment);

        return BnplRepaymentResponse.builder()
                .repaymentId(repayment.getId())
                .quoteId(quote.getId())
                .amount(quote.getActualAmount())
                .restoredAvailableLimit(profile.getAvailableLimit())
                .profileStatus(profile.getStatus())
                .allocations(allocationResponses)
                .build();
    }

    public static String calculateDebtsHash(List<BnplDebt> debts) {
        if (debts == null || debts.isEmpty()) {
            return sha256("EMPTY");
        }
        List<String> items = debts.stream()
                .map(d -> d.getId().toString() + ":" + d.getRemainingAmount() + ":" + d.getFeeAmount())
                .sorted()
                .toList();
        String joined = String.join("|", items);
        return sha256(joined);
    }

    private static String sha256(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] hash = md.digest(input.getBytes(StandardCharsets.UTF_8));
            StringBuilder hexString = new StringBuilder();
            for (byte b : hash) {
                String hex = Integer.toHexString(0xff & b);
                if (hex.length() == 1) hexString.append('0');
                hexString.append(hex);
            }
            return hexString.toString();
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException("SHA-256 algorithm not found", e);
        }
    }

    private static class WaterfallPlan {
        BnplDebt debt;
        long principalPaid = 0L;
        long feePaid = 0L;

        WaterfallPlan(BnplDebt debt) {
            this.debt = debt;
        }
    }

    private List<WaterfallPlan> computeWaterfallPlans(List<BnplDebt> openDebts, long actualAmount, LocalDate today) {
        Map<UUID, WaterfallPlan> planMap = new LinkedHashMap<>();
        for (BnplDebt d : openDebts) {
            planMap.put(d.getId(), new WaterfallPlan(d));
        }

        List<BnplDebt> overdueDebts = openDebts.stream()
                .filter(d -> d.getStatus() == BnplDebtStatus.OVERDUE || d.isOverdue() || d.getDueDate().isBefore(today))
                .toList();

        List<BnplDebt> normalDebts = openDebts.stream()
                .filter(d -> !(d.getStatus() == BnplDebtStatus.OVERDUE || d.isOverdue() || d.getDueDate().isBefore(today)))
                .toList();

        long remainingPool = actualAmount;

        // 1. Phí trễ hạn của các khoản nợ quá hạn (due_date ASC)
        for (BnplDebt d : overdueDebts) {
            if (remainingPool <= 0) break;
            long unpaidFee = Math.max(0, d.getFeeAmount() - d.getFeePaid());
            if (unpaidFee > 0) {
                long pay = Math.min(remainingPool, unpaidFee);
                planMap.get(d.getId()).feePaid += pay;
                remainingPool -= pay;
            }
        }

        // 2. Tiền gốc của các khoản nợ quá hạn cũ nhất (due_date ASC)
        for (BnplDebt d : overdueDebts) {
            if (remainingPool <= 0) break;
            long unpaidPrincipal = d.getRemainingAmount();
            if (unpaidPrincipal > 0) {
                long pay = Math.min(remainingPool, unpaidPrincipal);
                planMap.get(d.getId()).principalPaid += pay;
                remainingPool -= pay;
            }
        }

        // 3. Tiền gốc của các khoản nợ trong hạn (due_date ASC)
        for (BnplDebt d : normalDebts) {
            if (remainingPool <= 0) break;
            long unpaidPrincipal = d.getRemainingAmount();
            if (unpaidPrincipal > 0) {
                long pay = Math.min(remainingPool, unpaidPrincipal);
                planMap.get(d.getId()).principalPaid += pay;
                remainingPool -= pay;
            }
        }

        // 4. Phí của các khoản nợ trong hạn (nếu có)
        for (BnplDebt d : normalDebts) {
            if (remainingPool <= 0) break;
            long unpaidFee = Math.max(0, d.getFeeAmount() - d.getFeePaid());
            if (unpaidFee > 0) {
                long pay = Math.min(remainingPool, unpaidFee);
                planMap.get(d.getId()).feePaid += pay;
                remainingPool -= pay;
            }
        }

        return planMap.values().stream()
                .filter(p -> p.principalPaid > 0 || p.feePaid > 0)
                .toList();
    }

    private List<BnplAllocationPreviewResponse> previewWaterfall(List<BnplDebt> openDebts, long actualAmount, LocalDate today) {
        List<WaterfallPlan> plans = computeWaterfallPlans(openDebts, actualAmount, today);
        return plans.stream()
                .map(p -> BnplAllocationPreviewResponse.builder()
                        .debtId(p.debt.getId())
                        .serviceCode(p.debt.getServiceCode())
                        .dueDate(p.debt.getDueDate())
                        .principalPaid(p.principalPaid)
                        .feePaid(p.feePaid)
                        .totalPaid(p.principalPaid + p.feePaid)
                        .build())
                .toList();
    }

    private BnplProfileResponse toProfileResponse(BnplProfile profile) {
        long usedLimit = Math.max(0, profile.getCreditLimit() - profile.getAvailableLimit());
        return BnplProfileResponse.builder()
                .id(profile.getId())
                .userId(profile.getUserId())
                .creditLimit(profile.getCreditLimit())
                .availableLimit(profile.getAvailableLimit())
                .usedLimit(usedLimit)
                .status(profile.getStatus())
                .billingDay(profile.getBillingDay())
                .dueDay(profile.getDueDay())
                .termsVersion(profile.getTermsVersion())
                .termsAcceptedAt(profile.getTermsAcceptedAt())
                .restrictedSince(profile.getRestrictedSince())
                .build();
    }

    private PaymentServiceResponse toServiceResponse(PaymentService s) {
        return PaymentServiceResponse.builder()
                .id(s.getId())
                .code(s.getCode())
                .name(s.getName())
                .category(s.getCategory())
                .icon(s.getIcon())
                .isActive(s.isActive())
                .bnplSupported(s.isBnplSupported())
                .build();
    }

    private BnplDebtResponse toDebtResponse(BnplDebt d) {
        long totalRemaining = d.getRemainingAmount() + Math.max(0, d.getFeeAmount() - d.getFeePaid());
        return BnplDebtResponse.builder()
                .id(d.getId())
                .profileId(d.getProfileId())
                .userId(d.getUserId())
                .originalAmount(d.getOriginalAmount())
                .remainingAmount(d.getRemainingAmount())
                .feeAmount(d.getFeeAmount())
                .feePaid(d.getFeePaid())
                .totalRemaining(totalRemaining)
                .transactionId(d.getTransactionId())
                .serviceCode(d.getServiceCode())
                .billingCycle(d.getBillingCycle())
                .dueDate(d.getDueDate())
                .status(d.getStatus())
                .isOverdue(d.isOverdue())
                .paidAt(d.getPaidAt())
                .createdAt(d.getCreatedAt())
                .build();
    }
}
