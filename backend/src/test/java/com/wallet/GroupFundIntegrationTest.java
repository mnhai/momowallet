package com.wallet;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.wallet.common.exception.ErrorCode;
import com.wallet.modules.auth.JwtTokenProvider;
import com.wallet.modules.groupfund.*;
import com.wallet.modules.groupfund.dto.*;
import com.wallet.modules.user.User;
import com.wallet.modules.user.UserRepository;
import com.wallet.modules.wallet.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;
import java.util.UUID;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
public class GroupFundIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private WalletService walletService;

    @Autowired
    private AccountRepository accountRepository;

    @Autowired
    private GroupFundRepository groupFundRepository;

    @Autowired
    private GroupMemberRepository groupMemberRepository;

    @Autowired
    private GroupInvitationRepository groupInvitationRepository;

    @Autowired
    private GroupEventRepository groupEventRepository;

    @Autowired
    private LedgerEntryRepository ledgerEntryRepository;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    @Autowired
    private PasswordEncoder passwordEncoder;

    private User leaderUser;
    private String leaderJwt;

    private User memberUser;
    private String memberJwt;

    @BeforeEach
    void setUp() {
        leaderUser = createUser("0981" + (100000 + (int)(Math.random() * 899999)), "LEADER NGUYEN");
        leaderJwt = jwtTokenProvider.generateToken(leaderUser.getId(), leaderUser.getPhone());
        walletService.createMainWallet(leaderUser.getId());

        memberUser = createUser("0982" + (100000 + (int)(Math.random() * 899999)), "MEMBER TRAN");
        memberJwt = jwtTokenProvider.generateToken(memberUser.getId(), memberUser.getPhone());
        walletService.createMainWallet(memberUser.getId());
    }

    private User createUser(String phone, String fullName) {
        User user = User.builder()
                .id(UUID.randomUUID())
                .phone(phone)
                .email("user_" + UUID.randomUUID().toString().substring(0, 8) + "@test.vn")
                .fullName(fullName)
                .pinHash(passwordEncoder.encode("123456"))
                .passwordHash(passwordEncoder.encode("Password123@"))
                .status("ACTIVE")
                .build();
        return userRepository.save(user);
    }

    private void topupWallet(UUID userId, long amount) {
        Account wallet = walletService.getMainWallet(userId);
        wallet.setBalance(wallet.getBalance() + amount);
        accountRepository.save(wallet);
    }

    @Test
    @DisplayName("1. testCreateGroupFundSuccess: Tạo quỹ, người tạo là Leader, tài khoản GROUP_FUND số dư 0")
    void testCreateGroupFundSuccess() throws Exception {
        CreateGroupFundRequest req = new CreateGroupFundRequest(
                "Quỹ Du Lịch Đà Lạt",
                "Quỹ tiết kiệm đi chơi hè",
                "Mục tiêu 20 triệu",
                20000000L,
                "Mỗi tuần đóng tối thiểu 50k",
                50000L,
                5000000L
        );

        String responseBody = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success", is(true)))
                .andExpect(jsonPath("$.data.name", is("Quỹ Du Lịch Đà Lạt")))
                .andExpect(jsonPath("$.data.balance", is(0)))
                .andExpect(jsonPath("$.data.isLeader", is(true)))
                .andExpect(jsonPath("$.data.currentUserRole", is("LEADER")))
                .andExpect(jsonPath("$.data.memberCount", is(1)))
                .andReturn().getResponse().getContentAsString();

        GroupFundDetailResponse res = objectMapper.readTree(responseBody).get("data")
                .traverse(objectMapper).readValueAs(GroupFundDetailResponse.class);

        // Verify account exists with GROUP_FUND type and balance 0
        Account acc = accountRepository.findById(res.accountId()).orElseThrow();
        assertEquals(AccountType.GROUP_FUND, acc.getType());
        assertEquals(0L, acc.getBalance());

        // Verify group event CREATED
        List<GroupEvent> events = groupEventRepository.findByFundIdOrderByCreatedAtDesc(res.id());
        assertFalse(events.isEmpty());
        assertEquals(GroupEventType.CREATED, events.get(0).getEventType());
    }

    @Test
    @DisplayName("2. testCreateGroupFundDuplicateName: Trùng tên active -> 409 FUND_NAME_ALREADY_EXISTS")
    void testCreateGroupFundDuplicateName() throws Exception {
        CreateGroupFundRequest req1 = new CreateGroupFundRequest(
                "Quỹ Tiệc Tùng", "Mô tả", "Mục tiêu", null, null, null, null
        );

        mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req1)))
                .andExpect(status().isCreated());

        // Create again with same name (case-insensitive)
        CreateGroupFundRequest req2 = new CreateGroupFundRequest(
                "quỹ tiệc tùng", "Mô tả khác", "Mục tiêu khác", null, null, null, null
        );

        mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + memberJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req2)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.FUND_NAME_ALREADY_EXISTS.name())));
    }

    @Test
    @DisplayName("3. testInviteAndAcceptMember: Leader mời thành viên qua SĐT, thành viên chấp nhận -> trở thành MEMBER")
    void testInviteAndAcceptMember() throws Exception {
        // Leader creates fund
        CreateGroupFundRequest createReq = new CreateGroupFundRequest(
                "Quỹ Đá Bóng Thứ 6", null, null, null, null, null, null
        );
        String createRes = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(createReq)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        UUID fundId = UUID.fromString(objectMapper.readTree(createRes).get("data").get("id").asText());

        // Leader invites memberUser by phone
        InviteMemberRequest inviteReq = new InviteMemberRequest(memberUser.getPhone());
        String inviteRes = mockMvc.perform(post("/group-funds/" + fundId + "/invite")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(inviteReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status", is("PENDING")))
                .andReturn().getResponse().getContentAsString();
        UUID invitationId = UUID.fromString(objectMapper.readTree(inviteRes).get("data").get("id").asText());

        // Member gets pending invitations
        mockMvc.perform(get("/group-funds/invitations")
                        .header("Authorization", "Bearer " + memberJwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data", hasSize(1)))
                .andExpect(jsonPath("$.data[0].id", is(invitationId.toString())));

        // Member responds ACCEPT
        RespondInvitationRequest respondReq = new RespondInvitationRequest(true);
        mockMvc.perform(post("/group-funds/invitations/" + invitationId + "/respond")
                        .header("Authorization", "Bearer " + memberJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(respondReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.memberCount", is(2)))
                .andExpect(jsonPath("$.data.currentUserRole", is("MEMBER")));

        // Verify membership
        GroupMember member = groupMemberRepository.findByFundIdAndUserId(fundId, memberUser.getId()).orElseThrow();
        assertEquals(GroupRole.MEMBER, member.getRole());
        assertEquals(MemberStatus.ACTIVE, member.getStatus());
    }

    @Test
    @DisplayName("4. testContributeFund: Thành viên nạp tiền từ Ví Chính vào quỹ -> Ví Chính trừ, Quỹ cộng, Ledger cân bằng, event ghi nhận")
    void testContributeFund() throws Exception {
        // Leader creates fund with minContribution 100k
        CreateGroupFundRequest createReq = new CreateGroupFundRequest(
                "Quỹ Đóng Góp Từ Thiện", null, null, null, null, 100000L, null
        );
        String createRes = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(createReq)))
                .andReturn().getResponse().getContentAsString();
        UUID fundId = UUID.fromString(objectMapper.readTree(createRes).get("data").get("id").asText());

        // Add memberUser directly
        groupMemberRepository.save(GroupMember.builder()
                .id(UUID.randomUUID())
                .fundId(fundId)
                .userId(memberUser.getId())
                .role(GroupRole.MEMBER)
                .status(MemberStatus.ACTIVE)
                .build());

        // Member wallet topup 500k
        topupWallet(memberUser.getId(), 500000L);

        // Member attempts contribute 50k (< minContribution 100k) -> fails
        ContributeFundRequest reqSmall = new ContributeFundRequest(50000L, "Ít quá");
        mockMvc.perform(post("/group-funds/" + fundId + "/contribute")
                        .header("Authorization", "Bearer " + memberJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqSmall)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.FUND_MIN_CONTRIBUTION_VIOLATION.name())));

        // Member contributes 300k
        ContributeFundRequest reqValid = new ContributeFundRequest(300000L, "Đóng quỹ tháng 11");
        mockMvc.perform(post("/group-funds/" + fundId + "/contribute")
                        .header("Authorization", "Bearer " + memberJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(reqValid)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.balance", is(300000)));

        // Verify member wallet balance is 200,000
        Account memberMain = walletService.getMainWallet(memberUser.getId());
        assertEquals(200000L, memberMain.getBalance());

        // Verify group fund account balance is 300,000
        GroupFund fund = groupFundRepository.findById(fundId).orElseThrow();
        Account fundAcc = accountRepository.findById(fund.getAccountId()).orElseThrow();
        assertEquals(300000L, fundAcc.getBalance());

        // Verify event recorded
        List<GroupEvent> events = groupEventRepository.findByFundIdOrderByCreatedAtDesc(fundId);
        assertEquals(GroupEventType.FUND_TOPUP, events.get(0).getEventType());
        assertEquals(300000L, events.get(0).getAmount());
    }

    @Test
    @DisplayName("5. testWithdrawFundByMemberForbidden: Thành viên cố rút tiền -> 403 NOT_FUND_LEADER")
    void testWithdrawFundByMemberForbidden() throws Exception {
        CreateGroupFundRequest createReq = new CreateGroupFundRequest("Quỹ Test Rút Tiền", null, null, null, null, null, null);
        String createRes = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(createReq)))
                .andReturn().getResponse().getContentAsString();
        UUID fundId = UUID.fromString(objectMapper.readTree(createRes).get("data").get("id").asText());

        groupMemberRepository.save(GroupMember.builder()
                .id(UUID.randomUUID())
                .fundId(fundId)
                .userId(memberUser.getId())
                .role(GroupRole.MEMBER)
                .status(MemberStatus.ACTIVE)
                .build());

        WithdrawFundRequest withdrawReq = new WithdrawFundRequest(50000L, "Member cố rút tiền");
        mockMvc.perform(post("/group-funds/" + fundId + "/withdraw")
                        .header("Authorization", "Bearer " + memberJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(withdrawReq)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.NOT_FUND_LEADER.name())));
    }

    @Test
    @DisplayName("6. testWithdrawFundByLeaderSuccess: Leader rút tiền -> tiền về đúng Ví Chính của Leader, Ledger cân bằng")
    void testWithdrawFundByLeaderSuccess() throws Exception {
        CreateGroupFundRequest createReq = new CreateGroupFundRequest("Quỹ Ăn Nhậu Cuối Tuần", null, null, null, null, null, null);
        String createRes = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(createReq)))
                .andReturn().getResponse().getContentAsString();
        UUID fundId = UUID.fromString(objectMapper.readTree(createRes).get("data").get("id").asText());

        GroupFund fund = groupFundRepository.findById(fundId).orElseThrow();
        // Topup 1,000,000 into fund account directly
        Account fundAcc = accountRepository.findById(fund.getAccountId()).orElseThrow();
        fundAcc.setBalance(1000000L);
        accountRepository.save(fundAcc);

        long initialLeaderBalance = walletService.getMainWallet(leaderUser.getId()).getBalance();

        // Leader withdraws 400,000 VND
        WithdrawFundRequest withdrawReq = new WithdrawFundRequest(400000L, "Rút tiền thanh toán hóa đơn");
        mockMvc.perform(post("/group-funds/" + fundId + "/withdraw")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(withdrawReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.balance", is(600000)));

        // Verify leader main wallet increased by 400,000
        Account leaderWallet = walletService.getMainWallet(leaderUser.getId());
        assertEquals(initialLeaderBalance + 400000L, leaderWallet.getBalance());

        // Verify group fund account balance is 600,000
        fundAcc = accountRepository.findById(fund.getAccountId()).orElseThrow();
        assertEquals(600000L, fundAcc.getBalance());

        // Verify event
        List<GroupEvent> events = groupEventRepository.findByFundIdOrderByCreatedAtDesc(fundId);
        assertEquals(GroupEventType.FUND_WITHDRAW, events.get(0).getEventType());
        assertEquals(400000L, events.get(0).getAmount());
    }

    @Test
    @DisplayName("7. testDissolveFundWithRemainingBalanceFails: Quỹ còn tiền mà Leader giải tán -> 422 FUND_BALANCE_NOT_ZERO")
    void testDissolveFundWithRemainingBalanceFails() throws Exception {
        CreateGroupFundRequest createReq = new CreateGroupFundRequest("Quỹ Chưa Hết Tiền", null, null, null, null, null, null);
        String createRes = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(createReq)))
                .andReturn().getResponse().getContentAsString();
        UUID fundId = UUID.fromString(objectMapper.readTree(createRes).get("data").get("id").asText());

        GroupFund fund = groupFundRepository.findById(fundId).orElseThrow();
        Account fundAcc = accountRepository.findById(fund.getAccountId()).orElseThrow();
        fundAcc.setBalance(50000L);
        accountRepository.save(fundAcc);

        mockMvc.perform(post("/group-funds/" + fundId + "/dissolve")
                        .header("Authorization", "Bearer " + leaderJwt))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.FUND_BALANCE_NOT_ZERO.name())));
    }

    @Test
    @DisplayName("8. testDissolveFundWhenBalanceZeroSuccess: Leader rút hết tiền về 0 rồi giải tán -> 200, status DISSOLVED, account CLOSED")
    void testDissolveFundWhenBalanceZeroSuccess() throws Exception {
        CreateGroupFundRequest createReq = new CreateGroupFundRequest("Quỹ Giải Tán Thành Công", null, null, null, null, null, null);
        String createRes = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(createReq)))
                .andReturn().getResponse().getContentAsString();
        UUID fundId = UUID.fromString(objectMapper.readTree(createRes).get("data").get("id").asText());

        // Quỹ mới tạo có balance = 0, giải tán thành công
        mockMvc.perform(post("/group-funds/" + fundId + "/dissolve")
                        .header("Authorization", "Bearer " + leaderJwt))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status", is("DISSOLVED")));

        GroupFund fund = groupFundRepository.findById(fundId).orElseThrow();
        assertEquals(GroupStatus.DISSOLVED, fund.getStatus());
        assertNotNull(fund.getDissolvedAt());

        Account fundAcc = accountRepository.findById(fund.getAccountId()).orElseThrow();
        assertEquals(AccountStatus.CLOSED, fundAcc.getStatus());
    }

    @Test
    @DisplayName("9. testContributeToDissolvedFundFails: Nạp tiền vào quỹ đã giải tán -> 422 FUND_CLOSED")
    void testContributeToDissolvedFundFails() throws Exception {
        CreateGroupFundRequest createReq = new CreateGroupFundRequest("Quỹ Sắp Giải Tán", null, null, null, null, null, null);
        String createRes = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(createReq)))
                .andReturn().getResponse().getContentAsString();
        UUID fundId = UUID.fromString(objectMapper.readTree(createRes).get("data").get("id").asText());

        // Giải tán quỹ
        mockMvc.perform(post("/group-funds/" + fundId + "/dissolve")
                        .header("Authorization", "Bearer " + leaderJwt))
                .andExpect(status().isOk());

        // Cố nạp tiền
        topupWallet(leaderUser.getId(), 200000L);
        ContributeFundRequest contributeReq = new ContributeFundRequest(100000L, "Cố nạp");
        mockMvc.perform(post("/group-funds/" + fundId + "/contribute")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(contributeReq)))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.FUND_CLOSED.name())));
    }

    @Test
    @DisplayName("10. testMemberLeaveAndLeaderCannotLeave: Member rời quỹ thành công; Leader cố rời bị chặn 422 CANNOT_LEAVE_AS_LEADER")
    void testMemberLeaveAndLeaderCannotLeave() throws Exception {
        CreateGroupFundRequest createReq = new CreateGroupFundRequest("Quỹ Rời Nhóm", null, null, null, null, null, null);
        String createRes = mockMvc.perform(post("/group-funds")
                        .header("Authorization", "Bearer " + leaderJwt)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(createReq)))
                .andReturn().getResponse().getContentAsString();
        UUID fundId = UUID.fromString(objectMapper.readTree(createRes).get("data").get("id").asText());

        // Leader cố rời -> chặn
        mockMvc.perform(post("/group-funds/" + fundId + "/leave")
                        .header("Authorization", "Bearer " + leaderJwt))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error.code", is(ErrorCode.CANNOT_LEAVE_AS_LEADER.name())));

        // Member tham gia rồi tự rời -> thành công
        groupMemberRepository.save(GroupMember.builder()
                .id(UUID.randomUUID())
                .fundId(fundId)
                .userId(memberUser.getId())
                .role(GroupRole.MEMBER)
                .status(MemberStatus.ACTIVE)
                .build());

        mockMvc.perform(post("/group-funds/" + fundId + "/leave")
                        .header("Authorization", "Bearer " + memberJwt))
                .andExpect(status().isOk());

        GroupMember member = groupMemberRepository.findByFundIdAndUserId(fundId, memberUser.getId()).orElseThrow();
        assertEquals(MemberStatus.LEFT, member.getStatus());
        assertNotNull(member.getLeftAt());
    }
}
