package com.wallet.modules.ekyc;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.ekyc.dto.EkycProfileResponse;
import com.wallet.modules.ekyc.dto.EkycSessionResponse;
import com.wallet.modules.ekyc.dto.EkycSubmitResponse;
import com.wallet.modules.ekyc.dto.UploadImageResponse;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.multipart.MultipartFile;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.OffsetDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class EkycService {

    private final EkycProfileRepository ekycProfileRepository;
    private final UserRepository userRepository;
    private final EkycProvider ekycProvider;
    private final TransactionTemplate transactionTemplate;

    @Transactional
    public EkycSessionResponse createSession(UUID userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND, "Không tìm thấy người dùng"));

        if ("VERIFIED".equalsIgnoreCase(user.getEkycStatus())) {
            throw new AppException(ErrorCode.VALIDATION_ERROR, "Tài khoản đã được định danh eKYC");
        }

        EkycProfile profile = EkycProfile.builder()
                .id(UUID.randomUUID())
                .userId(userId)
                .status(EkycStatus.INITIATED)
                .build();

        profile = ekycProfileRepository.save(profile);
        return new EkycSessionResponse(profile.getId(), profile.getUserId(), profile.getStatus(), profile.getCreatedAt());
    }

    @Transactional
    public UploadImageResponse uploadImage(UUID userId, UUID ekycId, ImageSlot slot, MultipartFile file, String simulatedPath) {
        EkycProfile profile = ekycProfileRepository.findByIdAndUserId(ekycId, userId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Không tìm thấy phiên eKYC"));

        String imageUrl;
        if (simulatedPath != null && !simulatedPath.isBlank()) {
            imageUrl = simulatedPath.trim();
        } else if (file != null && !file.isEmpty()) {
            String filename = ekycId + "_" + slot.name().toLowerCase() + ".jpg";
            imageUrl = "/uploads/ekyc/" + filename;
        } else {
            throw new AppException(ErrorCode.VALIDATION_ERROR, "Không có dữ liệu ảnh tải lên");
        }

        switch (slot) {
            case FRONT -> profile.setFrontImageUrl(imageUrl);
            case BACK -> profile.setBackImageUrl(imageUrl);
            case SELFIE -> profile.setSelfieImageUrl(imageUrl);
        }

        profile = ekycProfileRepository.save(profile);

        List<ImageSlot> missingSlots = new ArrayList<>();
        if (profile.getFrontImageUrl() == null || profile.getFrontImageUrl().isBlank()) {
            missingSlots.add(ImageSlot.FRONT);
        }
        if (profile.getBackImageUrl() == null || profile.getBackImageUrl().isBlank()) {
            missingSlots.add(ImageSlot.BACK);
        }
        if (profile.getSelfieImageUrl() == null || profile.getSelfieImageUrl().isBlank()) {
            missingSlots.add(ImageSlot.SELFIE);
        }

        boolean readyToSubmit = missingSlots.isEmpty();
        return new UploadImageResponse(profile.getId(), slot, imageUrl, missingSlots, readyToSubmit);
    }

    public EkycSubmitResponse submit(UUID userId, UUID ekycId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new AppException(ErrorCode.ACCOUNT_NOT_FOUND, "Không tìm thấy người dùng"));

        EkycProfile profile = ekycProfileRepository.findByIdAndUserId(ekycId, userId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Không tìm thấy phiên eKYC"));

        boolean missingFront = profile.getFrontImageUrl() == null || profile.getFrontImageUrl().isBlank();
        boolean missingBack = profile.getBackImageUrl() == null || profile.getBackImageUrl().isBlank();
        boolean missingSelfie = profile.getSelfieImageUrl() == null || profile.getSelfieImageUrl().isBlank();

        if (missingFront || missingBack || missingSelfie) {
            throw new AppException(ErrorCode.EKYC_IMAGE_QUALITY, "Vui lòng cung cấp đủ ảnh mặt trước, mặt sau và ảnh chân dung");
        }

        EkycVerificationResult result = ekycProvider.verify(
                profile.getFrontImageUrl(),
                profile.getBackImageUrl(),
                profile.getSelfieImageUrl()
        );

        if (!result.valid()) {
            profile.setStatus(EkycStatus.REJECTED);
            profile.setRejectionReason(result.errorMessage());
            ekycProfileRepository.save(profile);

            ErrorCode errCode = "EKYC_IMAGE_QUALITY".equalsIgnoreCase(result.errorCode())
                    ? ErrorCode.EKYC_IMAGE_QUALITY
                    : ErrorCode.EKYC_REJECTED;
            throw new AppException(errCode, result.errorMessage());
        }

        String hash = hashIdCardNumber(result.idCardNumber());

        if (ekycProfileRepository.existsByIdCardNumberHashAndStatusAndUserIdNot(hash, EkycStatus.VERIFIED, userId)) {
            profile.setStatus(EkycStatus.REJECTED);
            profile.setRejectionReason("Số CCCD này đã được định danh cho tài khoản khác");
            ekycProfileRepository.save(profile);
            throw new AppException(ErrorCode.EKYC_REJECTED, "Số CCCD này đã được định danh cho tài khoản khác");
        }

        return transactionTemplate.execute(status -> {
            profile.setStatus(EkycStatus.VERIFIED);
            profile.setIdCardNumber(result.idCardNumber());
            profile.setIdCardNumberHash(hash);
            profile.setFullName(result.fullName());
            profile.setDateOfBirth(result.dateOfBirth());
            profile.setGender(result.gender());
            profile.setAddress(result.address());
            profile.setRejectionReason(null);
            profile.setVerifiedAt(OffsetDateTime.now());
            EkycProfile savedProfile = ekycProfileRepository.save(profile);

            user.setEkycStatus("VERIFIED");
            user.setFullName(result.fullName());
            userRepository.save(user);

            return new EkycSubmitResponse(
                    savedProfile.getId(),
                    savedProfile.getStatus(),
                    savedProfile.getIdCardNumber(),
                    savedProfile.getFullName(),
                    savedProfile.getDateOfBirth(),
                    savedProfile.getGender(),
                    savedProfile.getAddress(),
                    savedProfile.getRejectionReason(),
                    savedProfile.getVerifiedAt()
            );
        });
    }

    @Transactional(readOnly = true)
    public EkycProfileResponse getProfile(UUID userId, UUID ekycId) {
        EkycProfile profile = ekycProfileRepository.findByIdAndUserId(ekycId, userId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Không tìm thấy hồ sơ eKYC"));
        return toProfileResponse(profile);
    }

    @Transactional(readOnly = true)
    public EkycProfileResponse getMyEkyc(UUID userId) {
        EkycProfile profile = ekycProfileRepository.findTopByUserIdOrderByCreatedAtDesc(userId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Chưa có thông tin eKYC"));
        return toProfileResponse(profile);
    }

    public static String hashIdCardNumber(String idCardNumber) {
        if (idCardNumber == null) return null;
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] hash = md.digest(idCardNumber.trim().getBytes(StandardCharsets.UTF_8));
            StringBuilder hexString = new StringBuilder();
            for (byte b : hash) {
                String hex = Integer.toHexString(0xff & b);
                if (hex.length() == 1) hexString.append('0');
                hexString.append(hex);
            }
            return hexString.toString();
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException("SHA-256 algorithm not available", e);
        }
    }

    private EkycProfileResponse toProfileResponse(EkycProfile profile) {
        return new EkycProfileResponse(
                profile.getId(),
                profile.getUserId(),
                profile.getIdCardNumber(),
                profile.getFullName(),
                profile.getDateOfBirth(),
                profile.getGender(),
                profile.getAddress(),
                profile.getFrontImageUrl(),
                profile.getBackImageUrl(),
                profile.getSelfieImageUrl(),
                profile.getStatus(),
                profile.getRejectionReason(),
                profile.getVerifiedAt()
        );
    }
}
