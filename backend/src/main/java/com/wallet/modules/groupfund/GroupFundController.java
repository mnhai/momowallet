package com.wallet.modules.groupfund;

import com.wallet.common.api.ApiResponse;
import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.groupfund.dto.*;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/group-funds")
public class GroupFundController {

    private final GroupFundService groupFundService;

    public GroupFundController(GroupFundService groupFundService) {
        this.groupFundService = groupFundService;
    }

    private UUID getCurrentUserId() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null || !(auth.getPrincipal() instanceof UUID userId)) {
            throw new AppException(ErrorCode.UNAUTHORIZED, "Vui lòng đăng nhập");
        }
        return userId;
    }

    private String resolveIdempotencyKey(String key1, String key2) {
        if (key1 != null && !key1.isBlank()) return key1.trim();
        if (key2 != null && !key2.isBlank()) return key2.trim();
        return null;
    }

    @PostMapping
    public ResponseEntity<ApiResponse<GroupFundDetailResponse>> createFund(
            @Valid @RequestBody CreateGroupFundRequest request) {
        UUID userId = getCurrentUserId();
        GroupFundDetailResponse response = groupFundService.createFund(userId, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.ok(response));
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<GroupFundResponse>>> getMyFunds() {
        UUID userId = getCurrentUserId();
        List<GroupFundResponse> response = groupFundService.getMyFunds(userId);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping("/invitations")
    public ResponseEntity<ApiResponse<List<GroupInvitationResponse>>> getPendingInvitations() {
        UUID userId = getCurrentUserId();
        List<GroupInvitationResponse> response = groupFundService.getPendingInvitations(userId);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/invitations/{invitationId}/respond")
    public ResponseEntity<ApiResponse<GroupFundDetailResponse>> respondInvitation(
            @PathVariable UUID invitationId,
            @Valid @RequestBody RespondInvitationRequest request) {
        UUID userId = getCurrentUserId();
        GroupFundDetailResponse response = groupFundService.respondInvitation(userId, invitationId, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<GroupFundDetailResponse>> getFundDetail(
            @PathVariable UUID id) {
        UUID userId = getCurrentUserId();
        GroupFundDetailResponse response = groupFundService.getFundDetail(userId, id);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PutMapping("/{id}")
    public ResponseEntity<ApiResponse<GroupFundDetailResponse>> updateFund(
            @PathVariable UUID id,
            @Valid @RequestBody UpdateGroupFundRequest request) {
        UUID userId = getCurrentUserId();
        GroupFundDetailResponse response = groupFundService.updateFund(userId, id, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/{id}/invite")
    public ResponseEntity<ApiResponse<GroupInvitationResponse>> inviteMember(
            @PathVariable UUID id,
            @Valid @RequestBody InviteMemberRequest request) {
        UUID userId = getCurrentUserId();
        GroupInvitationResponse response = groupFundService.inviteMember(userId, id, request);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/{id}/contribute")
    public ResponseEntity<ApiResponse<GroupFundDetailResponse>> contribute(
            @PathVariable UUID id,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody ContributeFundRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = resolveIdempotencyKey(idempotencyKeyHeader, xIdempotencyKeyHeader);
        GroupFundDetailResponse response = groupFundService.contribute(userId, id, request, idempotencyKey);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/{id}/withdraw")
    public ResponseEntity<ApiResponse<GroupFundDetailResponse>> withdraw(
            @PathVariable UUID id,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKeyHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String xIdempotencyKeyHeader,
            @Valid @RequestBody WithdrawFundRequest request) {
        UUID userId = getCurrentUserId();
        String idempotencyKey = resolveIdempotencyKey(idempotencyKeyHeader, xIdempotencyKeyHeader);
        GroupFundDetailResponse response = groupFundService.withdraw(userId, id, request, idempotencyKey);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @PostMapping("/{id}/leave")
    public ResponseEntity<ApiResponse<Void>> leaveFund(
            @PathVariable UUID id) {
        UUID userId = getCurrentUserId();
        groupFundService.leaveFund(userId, id);
        return ResponseEntity.ok(ApiResponse.ok(null));
    }

    @DeleteMapping("/{id}/members/{memberUserId}")
    public ResponseEntity<ApiResponse<Void>> removeMember(
            @PathVariable UUID id,
            @PathVariable UUID memberUserId) {
        UUID userId = getCurrentUserId();
        groupFundService.removeMember(userId, id, memberUserId);
        return ResponseEntity.ok(ApiResponse.ok(null));
    }

    @PostMapping("/{id}/members/{memberUserId}/remove")
    public ResponseEntity<ApiResponse<Void>> removeMemberPost(
            @PathVariable UUID id,
            @PathVariable UUID memberUserId) {
        UUID userId = getCurrentUserId();
        groupFundService.removeMember(userId, id, memberUserId);
        return ResponseEntity.ok(ApiResponse.ok(null));
    }

    @PostMapping("/{id}/dissolve")
    public ResponseEntity<ApiResponse<GroupFundDetailResponse>> dissolveFund(
            @PathVariable UUID id) {
        UUID userId = getCurrentUserId();
        GroupFundDetailResponse response = groupFundService.dissolveFund(userId, id);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<GroupFundDetailResponse>> dissolveFundDelete(
            @PathVariable UUID id) {
        UUID userId = getCurrentUserId();
        GroupFundDetailResponse response = groupFundService.dissolveFund(userId, id);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }

    @GetMapping("/{id}/activities")
    public ResponseEntity<ApiResponse<List<GroupActivityResponse>>> getActivities(
            @PathVariable UUID id) {
        UUID userId = getCurrentUserId();
        List<GroupActivityResponse> response = groupFundService.getActivities(userId, id);
        return ResponseEntity.ok(ApiResponse.ok(response));
    }
}
