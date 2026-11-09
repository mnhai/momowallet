package com.wallet.modules.groupfund;

import com.wallet.common.exception.AppException;
import com.wallet.common.exception.ErrorCode;
import com.wallet.common.idempotency.IdempotencyRecord;
import com.wallet.common.idempotency.IdempotencyService;
import com.wallet.common.outbox.OutboxPublisher;
import com.wallet.modules.config.service.AppConfigService;
import com.wallet.modules.groupfund.dto.*;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.OffsetDateTime;
import java.util.*;
import java.util.concurrent.ThreadLocalRandom;

@Service
public class GroupFundService {

    private static final String BASE32_CHARS = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";
    private static final SecureRandom RANDOM = new SecureRandom();

    private final GroupFundRepository groupFundRepository;
    private final GroupMemberRepository groupMemberRepository;
    private final GroupInvitationRepository groupInvitationRepository;
    private final GroupEventRepository groupEventRepository;
    private final AccountRepository accountRepository;
    private final AccountHoldRepository accountHoldRepository;
    private final TransactionRepository transactionRepository;
    private final LedgerService ledgerService;
    private final UserRepository userRepository;
    private final AppConfigService appConfigService;
    private final IdempotencyService idempotencyService;
    private final OutboxPublisher outboxPublisher;

    public GroupFundService(GroupFundRepository groupFundRepository,
                            GroupMemberRepository groupMemberRepository,
                            GroupInvitationRepository groupInvitationRepository,
                            GroupEventRepository groupEventRepository,
                            AccountRepository accountRepository,
                            AccountHoldRepository accountHoldRepository,
                            TransactionRepository transactionRepository,
                            LedgerService ledgerService,
                            UserRepository userRepository,
                            AppConfigService appConfigService,
                            IdempotencyService idempotencyService,
                            OutboxPublisher outboxPublisher) {
        this.groupFundRepository = groupFundRepository;
        this.groupMemberRepository = groupMemberRepository;
        this.groupInvitationRepository = groupInvitationRepository;
        this.groupEventRepository = groupEventRepository;
        this.accountRepository = accountRepository;
        this.accountHoldRepository = accountHoldRepository;
        this.transactionRepository = transactionRepository;
        this.ledgerService = ledgerService;
        this.userRepository = userRepository;
        this.appConfigService = appConfigService;
        this.idempotencyService = idempotencyService;
        this.outboxPublisher = outboxPublisher;
    }

    private String generateUniqueGroupCode() {
        for (int i = 0; i < 20; i++) {
            StringBuilder sb = new StringBuilder(8);
            for (int j = 0; j < 8; j++) {
                sb.append(BASE32_CHARS.charAt(RANDOM.nextInt(BASE32_CHARS.length())));
            }
            String code = sb.toString();
            if (!groupFundRepository.existsByGroupCode(code)) {
                return code;
            }
        }
        return "GF" + System.currentTimeMillis() % 1000000;
    }

    @Transactional
    public GroupFundDetailResponse createFund(UUID userId, CreateGroupFundRequest req) {
        String trimmedName = req.name().trim();
        if (groupFundRepository.existsActiveByName(trimmedName)) {
            throw new AppException(ErrorCode.FUND_NAME_ALREADY_EXISTS);
        }

        String groupCode = generateUniqueGroupCode();

        Account fundAccount = Account.builder()
                .id(UUID.randomUUID())
                .ownerUserId(userId)
                .type(AccountType.GROUP_FUND)
                .balance(0L)
                .heldBalance(0L)
                .currency("VND")
                .status(AccountStatus.ACTIVE)
                .allowNegative(false)
                .build();
        fundAccount = accountRepository.save(fundAccount);

        UUID fundId = UUID.randomUUID();
        GroupFund fund = GroupFund.builder()
                .id(fundId)
                .groupCode(groupCode)
                .name(trimmedName)
                .description(req.description())
                .goalDescription(req.goalDescription())
                .targetAmount(req.targetAmount())
                .contributionRuleText(req.contributionRuleText())
                .minContribution(req.minContribution())
                .maxWithdrawPerTxn(req.maxWithdrawPerTxn())
                .leaderUserId(userId)
                .accountId(fundAccount.getId())
                .status(GroupStatus.ACTIVE)
                .build();
        fund = groupFundRepository.save(fund);

        GroupMember leaderMember = GroupMember.builder()
                .id(UUID.randomUUID())
                .fundId(fundId)
                .userId(userId)
                .role(GroupRole.LEADER)
                .status(MemberStatus.ACTIVE)
                .build();
        groupMemberRepository.save(leaderMember);

        GroupEvent event = GroupEvent.builder()
                .fundId(fundId)
                .eventType(GroupEventType.CREATED)
                .actorUserId(userId)
                .meta("Tạo quỹ nhóm: " + fund.getName())
                .build();
        groupEventRepository.save(event);

        outboxPublisher.publish("GROUP_FUND_CREATED", "GROUP_FUND", fundId.toString(), fund);

        return buildFundDetailResponse(fund, userId);
    }

    @Transactional(readOnly = true)
    public List<GroupFundResponse> getMyFunds(UUID userId) {
        List<GroupMember> memberships = groupMemberRepository.findByUserIdAndStatus(userId, MemberStatus.ACTIVE);
        List<GroupFundResponse> responses = new ArrayList<>();

        for (GroupMember member : memberships) {
            groupFundRepository.findById(member.getFundId()).ifPresent(fund -> {
                responses.add(buildFundResponse(fund, member.getRole()));
            });
        }

        return responses;
    }

    @Transactional(readOnly = true)
    public GroupFundDetailResponse getFundDetail(UUID userId, UUID fundId) {
        GroupFund fund = groupFundRepository.findById(fundId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        Optional<GroupMember> memberOpt = groupMemberRepository.findByFundIdAndUserId(fundId, userId);
        if (memberOpt.isEmpty() || memberOpt.get().getStatus() != MemberStatus.ACTIVE) {
            throw new AppException(ErrorCode.NOT_FUND_MEMBER);
        }

        return buildFundDetailResponse(fund, userId);
    }

    @Transactional
    public GroupFundDetailResponse updateFund(UUID userId, UUID fundId, UpdateGroupFundRequest req) {
        GroupFund fund = groupFundRepository.findById(fundId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        if (fund.getStatus() != GroupStatus.ACTIVE) {
            throw new AppException(ErrorCode.FUND_CLOSED);
        }

        if (!fund.getLeaderUserId().equals(userId)) {
            throw new AppException(ErrorCode.NOT_FUND_LEADER);
        }

        if (req.name() != null && !req.name().isBlank()) {
            String trimmedName = req.name().trim();
            if (groupFundRepository.existsActiveByNameAndIdNot(trimmedName, fundId)) {
                throw new AppException(ErrorCode.FUND_NAME_ALREADY_EXISTS);
            }
            fund.setName(trimmedName);
        }

        if (req.description() != null) {
            fund.setDescription(req.description());
        }
        if (req.goalDescription() != null) {
            fund.setGoalDescription(req.goalDescription());
        }
        if (req.targetAmount() != null) {
            fund.setTargetAmount(req.targetAmount());
        }
        if (req.contributionRuleText() != null) {
            fund.setContributionRuleText(req.contributionRuleText());
        }
        if (req.minContribution() != null) {
            fund.setMinContribution(req.minContribution());
        }
        if (req.maxWithdrawPerTxn() != null) {
            fund.setMaxWithdrawPerTxn(req.maxWithdrawPerTxn());
        }

        fund = groupFundRepository.save(fund);
        return buildFundDetailResponse(fund, userId);
    }

    @Transactional
    public GroupInvitationResponse inviteMember(UUID userId, UUID fundId, InviteMemberRequest req) {
        GroupFund fund = groupFundRepository.findById(fundId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        if (fund.getStatus() != GroupStatus.ACTIVE) {
            throw new AppException(ErrorCode.FUND_CLOSED);
        }

        if (!fund.getLeaderUserId().equals(userId)) {
            throw new AppException(ErrorCode.NOT_FUND_LEADER);
        }

        int maxMembers = appConfigService.getInt("group.max_members", 50);
        long currentMembers = groupMemberRepository.countByFundIdAndStatus(fundId, MemberStatus.ACTIVE);
        if (currentMembers >= maxMembers) {
            throw new AppException(ErrorCode.FUND_MEMBER_LIMIT_EXCEEDED);
        }

        String phone = req.phone().trim();
        Optional<User> inviteeOpt = userRepository.findByPhone(phone);
        if (inviteeOpt.isPresent()) {
            boolean alreadyMember = groupMemberRepository.existsByFundIdAndUserIdAndStatus(fundId, inviteeOpt.get().getId(), MemberStatus.ACTIVE);
            if (alreadyMember) {
                throw new AppException(ErrorCode.FUND_ALREADY_MEMBER);
            }
        }

        UUID invitationId = UUID.randomUUID();
        GroupInvitation invitation = GroupInvitation.builder()
                .id(invitationId)
                .fundId(fundId)
                .inviterUserId(userId)
                .inviteePhone(phone)
                .inviteeUserId(inviteeOpt.map(User::getId).orElse(null))
                .status(InvitationStatus.PENDING)
                .expiresAt(OffsetDateTime.now().plusDays(7))
                .build();
        invitation = groupInvitationRepository.save(invitation);

        GroupEvent event = GroupEvent.builder()
                .fundId(fundId)
                .eventType(GroupEventType.MEMBER_INVITED)
                .actorUserId(userId)
                .targetUserId(inviteeOpt.map(User::getId).orElse(null))
                .meta("Mời thành viên " + phone)
                .build();
        groupEventRepository.save(event);

        outboxPublisher.publish("GROUP_MEMBER_INVITED", "GROUP_INVITATION", invitationId.toString(), invitation);

        User leader = userRepository.findById(userId).orElse(null);
        String leaderName = leader != null ? leader.getFullName() : "Trưởng nhóm";

        return new GroupInvitationResponse(
                invitation.getId(),
                fund.getId(),
                fund.getName(),
                fund.getGroupCode(),
                userId,
                leaderName,
                phone,
                invitation.getStatus(),
                invitation.getExpiresAt(),
                invitation.getCreatedAt()
        );
    }

    @Transactional
    public List<GroupInvitationResponse> getPendingInvitations(UUID userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new AppException(ErrorCode.UNAUTHORIZED));

        List<GroupInvitation> invitations = groupInvitationRepository.findPendingForUser(userId, user.getPhone());
        List<GroupInvitationResponse> result = new ArrayList<>();
        OffsetDateTime now = OffsetDateTime.now();

        for (GroupInvitation inv : invitations) {
            if (inv.getExpiresAt().isBefore(now)) {
                inv.setStatus(InvitationStatus.EXPIRED);
                groupInvitationRepository.save(inv);
                continue;
            }

            Optional<GroupFund> fundOpt = groupFundRepository.findById(inv.getFundId());
            if (fundOpt.isEmpty() || fundOpt.get().getStatus() != GroupStatus.ACTIVE) {
                continue;
            }

            GroupFund fund = fundOpt.get();
            User inviter = userRepository.findById(inv.getInviterUserId()).orElse(null);
            String inviterName = inviter != null ? inviter.getFullName() : "Trưởng nhóm";

            result.add(new GroupInvitationResponse(
                    inv.getId(),
                    fund.getId(),
                    fund.getName(),
                    fund.getGroupCode(),
                    inv.getInviterUserId(),
                    inviterName,
                    inv.getInviteePhone(),
                    inv.getStatus(),
                    inv.getExpiresAt(),
                    inv.getCreatedAt()
            ));
        }

        return result;
    }

    @Transactional
    public GroupFundDetailResponse respondInvitation(UUID userId, UUID invitationId, RespondInvitationRequest req) {
        GroupInvitation invitation = groupInvitationRepository.findById(invitationId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_INVITATION_NOT_FOUND));

        if (invitation.getStatus() != InvitationStatus.PENDING) {
            throw new AppException(ErrorCode.FUND_INVITATION_NOT_PENDING);
        }

        if (invitation.getExpiresAt().isBefore(OffsetDateTime.now())) {
            invitation.setStatus(InvitationStatus.EXPIRED);
            groupInvitationRepository.save(invitation);
            throw new AppException(ErrorCode.FUND_INVITATION_EXPIRED);
        }

        User user = userRepository.findById(userId)
                .orElseThrow(() -> new AppException(ErrorCode.UNAUTHORIZED));

        boolean match = (invitation.getInviteeUserId() != null && invitation.getInviteeUserId().equals(userId))
                || user.getPhone().equals(invitation.getInviteePhone());
        if (!match) {
            throw new AppException(ErrorCode.FORBIDDEN);
        }

        GroupFund fund = groupFundRepository.findById(invitation.getFundId())
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        if (fund.getStatus() != GroupStatus.ACTIVE) {
            throw new AppException(ErrorCode.FUND_CLOSED);
        }

        if (Boolean.TRUE.equals(req.accept())) {
            int maxMembers = appConfigService.getInt("group.max_members", 50);
            long currentMembers = groupMemberRepository.countByFundIdAndStatus(fund.getId(), MemberStatus.ACTIVE);
            if (currentMembers >= maxMembers) {
                throw new AppException(ErrorCode.FUND_MEMBER_LIMIT_EXCEEDED);
            }

            Optional<GroupMember> existingMemberOpt = groupMemberRepository.findByFundIdAndUserId(fund.getId(), userId);
            if (existingMemberOpt.isPresent()) {
                GroupMember existing = existingMemberOpt.get();
                if (existing.getStatus() == MemberStatus.ACTIVE) {
                    throw new AppException(ErrorCode.FUND_ALREADY_MEMBER);
                }
                existing.setStatus(MemberStatus.ACTIVE);
                existing.setRole(GroupRole.MEMBER);
                existing.setJoinedAt(OffsetDateTime.now());
                existing.setLeftAt(null);
                existing.setRemovedAt(null);
                existing.setRemovedBy(null);
                groupMemberRepository.save(existing);
            } else {
                GroupMember member = GroupMember.builder()
                        .id(UUID.randomUUID())
                        .fundId(fund.getId())
                        .userId(userId)
                        .role(GroupRole.MEMBER)
                        .status(MemberStatus.ACTIVE)
                        .build();
                groupMemberRepository.save(member);
            }

            invitation.setStatus(InvitationStatus.ACCEPTED);
            invitation.setRespondedAt(OffsetDateTime.now());
            invitation.setInviteeUserId(userId);
            groupInvitationRepository.save(invitation);

            GroupEvent event = GroupEvent.builder()
                    .fundId(fund.getId())
                    .eventType(GroupEventType.MEMBER_JOINED)
                    .actorUserId(userId)
                    .meta("Thành viên tham gia: " + user.getFullName())
                    .build();
            groupEventRepository.save(event);

            outboxPublisher.publish("GROUP_MEMBER_JOINED", "GROUP_MEMBER", userId.toString(), fund);
        } else {
            invitation.setStatus(InvitationStatus.REJECTED);
            invitation.setRespondedAt(OffsetDateTime.now());
            groupInvitationRepository.save(invitation);

            GroupEvent event = GroupEvent.builder()
                    .fundId(fund.getId())
                    .eventType(GroupEventType.MEMBER_DECLINED)
                    .actorUserId(userId)
                    .meta("Từ chối tham gia quỹ: " + user.getFullName())
                    .build();
            groupEventRepository.save(event);
        }

        return buildFundDetailResponse(fund, userId);
    }

    @Transactional
    public GroupFundDetailResponse contribute(UUID userId, UUID fundId, ContributeFundRequest req, String idempotencyKey) {
        GroupFund fund = groupFundRepository.findById(fundId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        if (fund.getStatus() != GroupStatus.ACTIVE) {
            throw new AppException(ErrorCode.FUND_CLOSED);
        }

        GroupMember member = groupMemberRepository.findByFundIdAndUserIdAndStatus(fundId, userId, MemberStatus.ACTIVE)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FUND_MEMBER));

        if (fund.getMinContribution() != null && req.amount() < fund.getMinContribution()) {
            throw new AppException(ErrorCode.FUND_MIN_CONTRIBUTION_VIOLATION);
        }

        String requestHash = IdempotencyService.computeHash(userId + ":" + fundId + ":" + req.amount());
        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            Optional<IdempotencyRecord> cached = idempotencyService.claim(idempotencyKey, userId, requestHash, 3600);
            if (cached.isPresent()) {
                return buildFundDetailResponse(fund, userId);
            }
        }

        Account mainWallet = accountRepository.findByOwnerUserIdAndTypeForUpdate(userId, AccountType.MAIN_WALLET)
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        if (mainWallet.getAvailableBalance() < req.amount()) {
            throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
        }

        Account fundAccount = accountRepository.findByIdForUpdate(fund.getAccountId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        String txnCode = "GFT" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.FUND_TOPUP)
                .status(TransactionStatus.SUCCESS)
                .amount(req.amount())
                .fee(0L)
                .initiatorUserId(userId)
                .counterpartyUserId(null)
                .note(req.note() != null && !req.note().isBlank() ? req.note() : ("Đóng góp quỹ nhóm: " + fund.getName()))
                .idempotencyKey(idempotencyKey)
                .requestHash(requestHash)
                .completedAt(OffsetDateTime.now())
                .build();
        txn = transactionRepository.save(txn);

        List<PostEntry> entries = List.of(
                new PostEntry(mainWallet.getId(), LedgerDirection.DEBIT, req.amount(), -req.amount()),
                new PostEntry(fundAccount.getId(), LedgerDirection.CREDIT, req.amount(), req.amount())
        );
        ledgerService.executePosting(txn, entries);

        GroupEvent event = GroupEvent.builder()
                .fundId(fundId)
                .eventType(GroupEventType.FUND_TOPUP)
                .actorUserId(userId)
                .amount(req.amount())
                .transactionId(txn.getId())
                .meta(req.note())
                .build();
        groupEventRepository.save(event);

        outboxPublisher.publish("GROUP_FUND_TOPUP", "TRANSACTION", txn.getId().toString(), txn);

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            idempotencyService.complete(idempotencyKey, userId, 200, txn.getId().toString());
        }

        return buildFundDetailResponse(fund, userId);
    }

    @Transactional
    public GroupFundDetailResponse withdraw(UUID userId, UUID fundId, WithdrawFundRequest req, String idempotencyKey) {
        GroupFund fund = groupFundRepository.findById(fundId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        if (fund.getStatus() != GroupStatus.ACTIVE) {
            throw new AppException(ErrorCode.FUND_CLOSED);
        }

        if (!fund.getLeaderUserId().equals(userId)) {
            throw new AppException(ErrorCode.NOT_FUND_LEADER);
        }

        if (fund.getMaxWithdrawPerTxn() != null && req.amount() > fund.getMaxWithdrawPerTxn()) {
            throw new AppException(ErrorCode.FUND_WITHDRAW_RULE_VIOLATION);
        }

        String requestHash = IdempotencyService.computeHash(userId + ":" + fundId + ":" + req.amount());
        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            Optional<IdempotencyRecord> cached = idempotencyService.claim(idempotencyKey, userId, requestHash, 3600);
            if (cached.isPresent()) {
                return buildFundDetailResponse(fund, userId);
            }
        }

        Account fundAccount = accountRepository.findByIdForUpdate(fund.getAccountId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        if (fundAccount.getAvailableBalance() < req.amount()) {
            throw new AppException(ErrorCode.INSUFFICIENT_BALANCE);
        }

        Account leaderMainWallet = accountRepository.findByOwnerUserIdAndTypeForUpdate(userId, AccountType.MAIN_WALLET)
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        String txnCode = "GFW" + System.currentTimeMillis() + String.format("%04d", ThreadLocalRandom.current().nextInt(10000));
        Transaction txn = Transaction.builder()
                .id(UUID.randomUUID())
                .code(txnCode)
                .type(TransactionType.FUND_WITHDRAW)
                .status(TransactionStatus.SUCCESS)
                .amount(req.amount())
                .fee(0L)
                .initiatorUserId(userId)
                .counterpartyUserId(null)
                .note(req.note() != null && !req.note().isBlank() ? req.note() : ("Rút tiền quỹ nhóm: " + fund.getName()))
                .idempotencyKey(idempotencyKey)
                .requestHash(requestHash)
                .completedAt(OffsetDateTime.now())
                .build();
        txn = transactionRepository.save(txn);

        List<PostEntry> entries = List.of(
                new PostEntry(fundAccount.getId(), LedgerDirection.DEBIT, req.amount(), -req.amount()),
                new PostEntry(leaderMainWallet.getId(), LedgerDirection.CREDIT, req.amount(), req.amount())
        );
        ledgerService.executePosting(txn, entries);

        GroupEvent event = GroupEvent.builder()
                .fundId(fundId)
                .eventType(GroupEventType.FUND_WITHDRAW)
                .actorUserId(userId)
                .amount(req.amount())
                .transactionId(txn.getId())
                .meta(req.note())
                .build();
        groupEventRepository.save(event);

        outboxPublisher.publish("GROUP_FUND_WITHDRAW", "TRANSACTION", txn.getId().toString(), txn);

        if (idempotencyKey != null && !idempotencyKey.isBlank()) {
            idempotencyService.complete(idempotencyKey, userId, 200, txn.getId().toString());
        }

        return buildFundDetailResponse(fund, userId);
    }

    @Transactional
    public void leaveFund(UUID userId, UUID fundId) {
        GroupFund fund = groupFundRepository.findById(fundId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        if (fund.getStatus() != GroupStatus.ACTIVE) {
            throw new AppException(ErrorCode.FUND_CLOSED);
        }

        if (fund.getLeaderUserId().equals(userId)) {
            throw new AppException(ErrorCode.CANNOT_LEAVE_AS_LEADER);
        }

        GroupMember member = groupMemberRepository.findByFundIdAndUserIdAndStatus(fundId, userId, MemberStatus.ACTIVE)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FUND_MEMBER));

        member.setStatus(MemberStatus.LEFT);
        member.setLeftAt(OffsetDateTime.now());
        groupMemberRepository.save(member);

        GroupEvent event = GroupEvent.builder()
                .fundId(fundId)
                .eventType(GroupEventType.MEMBER_LEFT)
                .actorUserId(userId)
                .meta("Thành viên tự rời quỹ")
                .build();
        groupEventRepository.save(event);

        outboxPublisher.publish("GROUP_MEMBER_LEFT", "GROUP_MEMBER", member.getId().toString(), member);
    }

    @Transactional
    public void removeMember(UUID userId, UUID fundId, UUID targetMemberUserId) {
        GroupFund fund = groupFundRepository.findById(fundId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        if (fund.getStatus() != GroupStatus.ACTIVE) {
            throw new AppException(ErrorCode.FUND_CLOSED);
        }

        if (!fund.getLeaderUserId().equals(userId)) {
            throw new AppException(ErrorCode.NOT_FUND_LEADER);
        }

        if (fund.getLeaderUserId().equals(targetMemberUserId)) {
            throw new AppException(ErrorCode.CANNOT_REMOVE_LEADER);
        }

        GroupMember member = groupMemberRepository.findByFundIdAndUserIdAndStatus(fundId, targetMemberUserId, MemberStatus.ACTIVE)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FUND_MEMBER));

        member.setStatus(MemberStatus.REMOVED);
        member.setRemovedAt(OffsetDateTime.now());
        member.setRemovedBy(userId);
        groupMemberRepository.save(member);

        GroupEvent event = GroupEvent.builder()
                .fundId(fundId)
                .eventType(GroupEventType.MEMBER_REMOVED)
                .actorUserId(userId)
                .targetUserId(targetMemberUserId)
                .meta("Trưởng nhóm xóa thành viên")
                .build();
        groupEventRepository.save(event);

        outboxPublisher.publish("GROUP_MEMBER_REMOVED", "GROUP_MEMBER", member.getId().toString(), member);
    }

    @Transactional
    public GroupFundDetailResponse dissolveFund(UUID userId, UUID fundId) {
        GroupFund fund = groupFundRepository.findById(fundId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        if (fund.getStatus() != GroupStatus.ACTIVE) {
            throw new AppException(ErrorCode.FUND_CLOSED);
        }

        if (!fund.getLeaderUserId().equals(userId)) {
            throw new AppException(ErrorCode.NOT_FUND_LEADER);
        }

        Account fundAccount = accountRepository.findByIdForUpdate(fund.getAccountId())
                .orElseThrow(() -> new AppException(ErrorCode.WALLET_NOT_FOUND));

        if (fundAccount.getBalance() > 0 || fundAccount.getHeldBalance() > 0) {
            throw new AppException(ErrorCode.FUND_BALANCE_NOT_ZERO);
        }

        if (!accountHoldRepository.findByAccountIdAndStatus(fundAccount.getId(), HoldStatus.ACTIVE).isEmpty()) {
            throw new AppException(ErrorCode.FUND_HAS_PENDING_TXN);
        }

        fund.setStatus(GroupStatus.DISSOLVED);
        fund.setDissolvedAt(OffsetDateTime.now());
        fund = groupFundRepository.save(fund);

        fundAccount.setStatus(AccountStatus.CLOSED);
        accountRepository.save(fundAccount);

        GroupEvent event = GroupEvent.builder()
                .fundId(fundId)
                .eventType(GroupEventType.DISSOLVED)
                .actorUserId(userId)
                .meta("Giải tán quỹ nhóm")
                .build();
        groupEventRepository.save(event);

        outboxPublisher.publish("GROUP_FUND_DISSOLVED", "GROUP_FUND", fund.getId().toString(), fund);

        return buildFundDetailResponse(fund, userId);
    }

    @Transactional(readOnly = true)
    public List<GroupActivityResponse> getActivities(UUID userId, UUID fundId) {
        GroupFund fund = groupFundRepository.findById(fundId)
                .orElseThrow(() -> new AppException(ErrorCode.FUND_NOT_FOUND));

        Optional<GroupMember> memberOpt = groupMemberRepository.findByFundIdAndUserId(fundId, userId);
        if (memberOpt.isEmpty()) {
            throw new AppException(ErrorCode.NOT_FUND_MEMBER);
        }

        List<GroupEvent> events = groupEventRepository.findByFundIdOrderByCreatedAtDesc(fundId);
        List<GroupActivityResponse> responses = new ArrayList<>();

        for (GroupEvent ev : events) {
            String actorName = userRepository.findById(ev.getActorUserId())
                    .map(User::getFullName)
                    .orElse("Hệ thống");
            String targetName = ev.getTargetUserId() != null
                    ? userRepository.findById(ev.getTargetUserId()).map(User::getFullName).orElse(null)
                    : null;

            responses.add(new GroupActivityResponse(
                    ev.getId(),
                    ev.getFundId(),
                    ev.getEventType(),
                    ev.getActorUserId(),
                    actorName,
                    ev.getTargetUserId(),
                    targetName,
                    ev.getAmount(),
                    ev.getTransactionId(),
                    ev.getMeta(),
                    ev.getCreatedAt()
            ));
        }

        return responses;
    }

    private GroupFundResponse buildFundResponse(GroupFund fund, GroupRole currentUserRole) {
        Account acc = accountRepository.findById(fund.getAccountId()).orElse(null);
        long balance = acc != null ? acc.getBalance() : 0L;
        int memberCount = (int) groupMemberRepository.countByFundIdAndStatus(fund.getId(), MemberStatus.ACTIVE);

        User leader = userRepository.findById(fund.getLeaderUserId()).orElse(null);
        String leaderName = leader != null ? leader.getFullName() : "N/A";
        String leaderPhone = leader != null ? leader.getPhone() : "N/A";

        return new GroupFundResponse(
                fund.getId(),
                fund.getGroupCode(),
                fund.getName(),
                fund.getDescription(),
                fund.getGoalDescription(),
                fund.getTargetAmount(),
                fund.getContributionRuleText(),
                fund.getMinContribution(),
                fund.getMaxWithdrawPerTxn(),
                fund.getLeaderUserId(),
                leaderName,
                leaderPhone,
                fund.getAccountId(),
                balance,
                fund.getStatus(),
                memberCount,
                currentUserRole,
                fund.getCreatedAt(),
                fund.getDissolvedAt()
        );
    }

    private GroupFundDetailResponse buildFundDetailResponse(GroupFund fund, UUID currentUserId) {
        Account acc = accountRepository.findById(fund.getAccountId()).orElse(null);
        long balance = acc != null ? acc.getBalance() : 0L;

        List<GroupMember> activeMembers = groupMemberRepository.findByFundIdAndStatus(fund.getId(), MemberStatus.ACTIVE);
        int memberCount = activeMembers.size();

        User leader = userRepository.findById(fund.getLeaderUserId()).orElse(null);
        String leaderName = leader != null ? leader.getFullName() : "N/A";
        String leaderPhone = leader != null ? leader.getPhone() : "N/A";

        Optional<GroupMember> currentMemberOpt = groupMemberRepository.findByFundIdAndUserId(fund.getId(), currentUserId);
        GroupRole currentUserRole = currentMemberOpt.map(GroupMember::getRole).orElse(null);
        boolean isLeader = fund.getLeaderUserId().equals(currentUserId);
        boolean isMember = currentMemberOpt.isPresent() && currentMemberOpt.get().getStatus() == MemberStatus.ACTIVE;

        List<GroupMemberResponse> memberResponses = new ArrayList<>();
        for (GroupMember m : activeMembers) {
            User u = userRepository.findById(m.getUserId()).orElse(null);
            memberResponses.add(new GroupMemberResponse(
                    m.getId(),
                    m.getUserId(),
                    u != null ? u.getFullName() : "Thành viên",
                    u != null ? u.getPhone() : "N/A",
                    m.getRole(),
                    m.getStatus(),
                    m.getJoinedAt()
            ));
        }

        return new GroupFundDetailResponse(
                fund.getId(),
                fund.getGroupCode(),
                fund.getName(),
                fund.getDescription(),
                fund.getGoalDescription(),
                fund.getTargetAmount(),
                fund.getContributionRuleText(),
                fund.getMinContribution(),
                fund.getMaxWithdrawPerTxn(),
                fund.getLeaderUserId(),
                leaderName,
                leaderPhone,
                fund.getAccountId(),
                balance,
                fund.getStatus(),
                memberCount,
                currentUserRole,
                isLeader,
                isMember,
                memberResponses,
                fund.getCreatedAt(),
                fund.getDissolvedAt()
        );
    }
}
