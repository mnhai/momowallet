package com.wallet.modules.ekyc;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.ekyc.dto.EkycProfileResponse;
import com.wallet.modules.ekyc.dto.EkycSessionResponse;
import com.wallet.modules.ekyc.dto.EkycSubmitResponse;
import com.wallet.modules.ekyc.dto.UploadImageResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/ekyc")
@RequiredArgsConstructor
public class EkycController {

    private final EkycService ekycService;

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    @PostMapping("/sessions")
    public ResponseEntity<ApiResponse<EkycSessionResponse>> createSession() {
        UUID userId = getCurrentUserId();
        return ResponseEntity.ok(ApiResponse.ok(ekycService.createSession(userId)));
    }

    @PutMapping(value = "/{id}/images/{slot}", consumes = {MediaType.MULTIPART_FORM_DATA_VALUE, "multipart/form-data"})
    public ResponseEntity<ApiResponse<UploadImageResponse>> uploadMultipart(
            @PathVariable("id") UUID id,
            @PathVariable("slot") ImageSlot slot,
            @RequestParam(value = "file", required = false) MultipartFile file,
            @RequestParam(value = "image", required = false) MultipartFile image,
            @RequestParam(value = "imageUrl", required = false) String imageUrl) {
        UUID userId = getCurrentUserId();
        MultipartFile uploadFile = file != null ? file : image;
        UploadImageResponse response = ekycService.uploadImage(userId, id, slot, uploadFile, imageUrl);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PutMapping(value = "/{id}/images/{slot}", consumes = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<ApiResponse<UploadImageResponse>> uploadJson(
            @PathVariable("id") UUID id,
            @PathVariable("slot") ImageSlot slot,
            @RequestBody Map<String, Object> body) {
        UUID userId = getCurrentUserId();
        String simulatedPath = null;
        if (body != null) {
            if (body.get("imageUrl") != null) {
                simulatedPath = String.valueOf(body.get("imageUrl"));
            } else if (body.get("simulatedPath") != null) {
                simulatedPath = String.valueOf(body.get("simulatedPath"));
            }
        }
        UploadImageResponse response = ekycService.uploadImage(userId, id, slot, null, simulatedPath);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PutMapping(value = "/{id}/images/{slot}")
    public ResponseEntity<ApiResponse<UploadImageResponse>> uploadParam(
            @PathVariable("id") UUID id,
            @PathVariable("slot") ImageSlot slot,
            @RequestParam(value = "imageUrl", required = false) String imageUrl,
            @RequestParam(value = "simulatedPath", required = false) String simulatedPath) {
        UUID userId = getCurrentUserId();
        String path = (imageUrl != null && !imageUrl.isBlank()) ? imageUrl : simulatedPath;
        UploadImageResponse response = ekycService.uploadImage(userId, id, slot, null, path);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/{id}/submit")
    public ResponseEntity<ApiResponse<EkycSubmitResponse>> submit(@PathVariable("id") UUID id) {
        UUID userId = getCurrentUserId();
        return ResponseEntity.ok(ApiResponse.ok(ekycService.submit(userId, id)));
    }

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<EkycProfileResponse>> getProfile(@PathVariable("id") UUID id) {
        UUID userId = getCurrentUserId();
        return ResponseEntity.ok(ApiResponse.ok(ekycService.getProfile(userId, id)));
    }

    @GetMapping("/me")
    public ResponseEntity<ApiResponse<EkycProfileResponse>> getMyEkyc() {
        UUID userId = getCurrentUserId();
        return ResponseEntity.ok(ApiResponse.ok(ekycService.getMyEkyc(userId)));
    }
}
