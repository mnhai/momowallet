package com.wallet.modules.bank;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.AuthChallenge;
import com.wallet.modules.auth.OtpService;
import com.wallet.modules.auth.StepUpService;
import com.wallet.modules.bank.dto.*;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.TransactionRepository;
import com.wallet.modules.wallet.TransactionStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

@Service
public class BankService {

    private static final int VERIFICATION_TTL_MINUTES = 10;

    private final BankRepository bankRepository;
    private final BankLinkRepository bankLinkRepository;
    private final BankLinkVerificationRepository bankLinkVerificationRepository;
    private final TransactionRepository transactionRepository;
    private final BankGateway bankGateway;
    private final StepUpService stepUpService;
    private final UserRepository userRepository;

    public BankService(BankRepository bankRepository,
                       BankLinkRepository bankLinkRepository,
                       BankLinkVerificationRepository bankLinkVerificationRepository,
                       TransactionRepository transactionRepository,
                       BankGateway bankGateway,
                       StepUpService stepUpService,
                       UserRepository userRepository) {
        this.bankRepository = bankRepository;
        this.bankLinkRepository = bankLinkRepository;
        this.bankLinkVerificationRepository = bankLinkVerificationRepository;
        this.transactionRepository = transactionRepository;
        this.bankGateway = bankGateway;
        this.stepUpService = stepUpService;
        this.userRepository = userRepository;
    }

    public List<BankResponse> getSupportedBanks() {
        return bankRepository.findAllByIsSupportedTrueOrderBySortOrderAscNameAsc().stream()
                .map(BankResponse::fromEntity)
                .toList();
    }

    public List<BankLinkResponse> getUserBankLinks(UUID userId) {
        return bankLinkRepository.findByUserIdAndStatus(userId, BankLinkStatus.ACTIVE).stream()
                .map(link -> {
                    Bank bank = bankRepository.findById(link.getBankId()).orElse(null);
                    return BankLinkResponse.fromEntity(link, bank);
                })
                .toList();
    }

    @Transactional
    public VerifyBankLinkResponse verifyBankLink(UUID userId, VerifyBankLinkRequest req) {
        Bank bank = bankRepository.findByCode(req.getBankCode().trim().toUpperCase())
                .orElseThrow(() -> new AppException(ErrorCode.BANK_UNSUPPORTED));

        if (!Boolean.TRUE.equals(bank.getIsSupported())) {
            throw new AppException(ErrorCode.BANK_UNSUPPORTED);
        }

        String rawAccount = req.getAccountNumber().trim();
        String accountHash = OtpService.sha256(rawAccount);
        String maskedAccount = maskAccountNumber(rawAccount);

        boolean exists = bankLinkRepository.existsByUserIdAndBankIdAndAccountNumberHashAndStatusIn(
                userId, bank.getId(), accountHash, List.of(BankLinkStatus.ACTIVE, BankLinkStatus.UNLINKING));
        if (exists) {
            throw new AppException(ErrorCode.BANK_LINK_ALREADY_EXISTS);
        }

        var verifyResult = bankGateway.verifyAccount(bank.getCode(), rawAccount, req.getAccountHolderName());
        if (!verifyResult.success()) {
            throw new AppException(ErrorCode.BAD_REQUEST, verifyResult.message());
        }

        String verifiedHolderName = verifyResult.accountHolderName() != null && !verifyResult.accountHolderName().isBlank()
                ? verifyResult.accountHolderName()
                : req.getAccountHolderName().trim().toUpperCase();

        UUID verificationId = UUID.randomUUID();
        OffsetDateTime expiresAt = OffsetDateTime.now().plusMinutes(VERIFICATION_TTL_MINUTES);
        String bindingHash = OtpService.sha256(verificationId.toString());

        User user = userRepository.findById(userId)
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND));

        AuthChallenge challenge = stepUpService.createChallenge(
                userId,
                "BANK_LINK",
                verificationId.toString(),
                "LINK_BANK",
                "PIN,OTP",
                bindingHash,
                user.getPhone()
        );

        BankLinkVerification verification = BankLinkVerification.builder()
                .id(verificationId)
                .userId(userId)
                .bankId(bank.getId())
                .accountNumberHash(accountHash)
                .accountNumberMasked(maskedAccount)
                .accountHolderName(verifiedHolderName)
                .challengeId(challenge.getId())
                .status(VerificationStatus.PENDING)
                .expiresAt(expiresAt)
                .build();
        bankLinkVerificationRepository.save(verification);

        return VerifyBankLinkResponse.builder()
                .verificationId(verificationId)
                .challengeId(challenge.getId())
                .accountHolderNameMasked(maskAccountHolderName(verifiedHolderName))
                .accountNumberMasked(maskedAccount)
                .expiresAt(expiresAt)
                .build();
    }

    @Transactional
    public BankLinkResponse linkBank(UUID userId, String authToken, LinkBankRequest req) {
        String bindingHash = OtpService.sha256(req.getVerificationId().toString());
        stepUpService.consumeAuthToken(authToken, "LINK_BANK", req.getVerificationId().toString(), bindingHash);

        BankLinkVerification verification = bankLinkVerificationRepository
                .findByIdAndUserIdAndStatus(req.getVerificationId(), userId, VerificationStatus.PENDING)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Yêu cầu xác thực liên kết không tồn tại hoặc đã được xử lý"));

        if (verification.getExpiresAt().isBefore(OffsetDateTime.now())) {
            verification.setStatus(VerificationStatus.EXPIRED);
            bankLinkVerificationRepository.save(verification);
            throw new AppException(ErrorCode.OTP_EXPIRED, "Yêu cầu xác thực liên kết đã hết hạn");
        }

        boolean exists = bankLinkRepository.existsByUserIdAndBankIdAndAccountNumberHashAndStatusIn(
                userId, verification.getBankId(), verification.getAccountNumberHash(),
                List.of(BankLinkStatus.ACTIVE, BankLinkStatus.UNLINKING));
        if (exists) {
            throw new AppException(ErrorCode.BANK_LINK_ALREADY_EXISTS);
        }

        BankLink bankLink = BankLink.builder()
                .id(UUID.randomUUID())
                .userId(userId)
                .bankId(verification.getBankId())
                .accountNumberHash(verification.getAccountNumberHash())
                .accountNumberMasked(verification.getAccountNumberMasked())
                .accountHolderName(verification.getAccountHolderName())
                .bankRef("MOCK-REF-" + UUID.randomUUID())
                .status(BankLinkStatus.ACTIVE)
                .linkedAt(OffsetDateTime.now())
                .build();
        bankLink = bankLinkRepository.save(bankLink);

        verification.setStatus(VerificationStatus.CONSUMED);
        bankLinkVerificationRepository.save(verification);

        Bank bank = bankRepository.findById(bankLink.getBankId()).orElse(null);
        return BankLinkResponse.fromEntity(bankLink, bank);
    }

    public UnlinkCheckResponse checkCanUnlink(UUID userId, UUID bankLinkId) {
        BankLink bankLink = bankLinkRepository.findByIdAndUserId(bankLinkId, userId)
                .orElseThrow(() -> new AppException(ErrorCode.BANK_LINK_NOT_FOUND));

        long pendingTxnCount = transactionRepository.countByBankLinkIdAndStatus(bankLinkId, TransactionStatus.PENDING);
        if (pendingTxnCount > 0) {
            return new UnlinkCheckResponse(false, "Tài khoản có giao dịch đang chờ xử lý");
        }
        return new UnlinkCheckResponse(true, null);
    }

    @Transactional
    public BankLinkResponse unlinkBank(UUID userId, UUID bankLinkId, String authToken) {
        BankLink bankLink = bankLinkRepository.findByIdAndUserId(bankLinkId, userId)
                .orElseThrow(() -> new AppException(ErrorCode.BANK_LINK_NOT_FOUND));

        if (bankLink.getStatus() != BankLinkStatus.ACTIVE) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Liên kết ngân hàng không ở trạng thái hoạt động");
        }

        long pendingTxnCount = transactionRepository.countByBankLinkIdAndStatus(bankLinkId, TransactionStatus.PENDING);
        if (pendingTxnCount > 0) {
            throw new AppException(ErrorCode.BANK_LINK_HAS_PENDING_TXN);
        }

        String bindingHash = OtpService.sha256(bankLinkId.toString());
        stepUpService.consumeAuthToken(authToken, "UNLINK_BANK", bankLinkId.toString(), bindingHash);

        bankLink.setStatus(BankLinkStatus.UNLINKING);
        bankLinkRepository.save(bankLink);

        bankGateway.unlink(bankLink.getBankRef());

        bankLink.setStatus(BankLinkStatus.UNLINKED);
        bankLink.setUnlinkedAt(OffsetDateTime.now());
        bankLink = bankLinkRepository.save(bankLink);

        Bank bank = bankRepository.findById(bankLink.getBankId()).orElse(null);
        return BankLinkResponse.fromEntity(bankLink, bank);
    }

    private String maskAccountNumber(String accountNumber) {
        if (accountNumber == null || accountNumber.isBlank()) return "****";
        if (accountNumber.length() <= 4) {
            return "****" + accountNumber;
        }
        return "****" + accountNumber.substring(accountNumber.length() - 4);
    }

    private String maskAccountHolderName(String name) {
        if (name == null || name.isBlank()) return "";
        String[] parts = name.trim().split("\\s+");
        if (parts.length <= 1) return parts[0];
        StringBuilder sb = new StringBuilder();
        sb.append(parts[0]);
        for (int i = 1; i < parts.length - 1; i++) {
            sb.append(" ***");
        }
        if (parts.length > 1) {
            sb.append(" ").append(parts[parts.length - 1]);
        }
        return sb.toString();
    }
}
