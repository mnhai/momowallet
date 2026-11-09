package com.wallet.modules.groupfund;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface GroupInvitationRepository extends JpaRepository<GroupInvitation, UUID> {

    List<GroupInvitation> findByInviteePhoneAndStatus(String inviteePhone, InvitationStatus status);

    List<GroupInvitation> findByInviteeUserIdAndStatus(UUID inviteeUserId, InvitationStatus status);

    @Query("SELECT i FROM GroupInvitation i WHERE (i.inviteeUserId = :userId OR i.inviteePhone = :phone) AND i.status = com.wallet.modules.groupfund.InvitationStatus.PENDING")
    List<GroupInvitation> findPendingForUser(@Param("userId") UUID userId, @Param("phone") String phone);

    List<GroupInvitation> findByFundIdAndStatus(UUID fundId, InvitationStatus status);

    boolean existsByFundIdAndInviteePhoneAndStatus(UUID fundId, String inviteePhone, InvitationStatus status);
}
