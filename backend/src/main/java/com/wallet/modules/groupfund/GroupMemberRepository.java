package com.wallet.modules.groupfund;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface GroupMemberRepository extends JpaRepository<GroupMember, UUID> {

    Optional<GroupMember> findByFundIdAndUserId(UUID fundId, UUID userId);

    Optional<GroupMember> findByFundIdAndUserIdAndStatus(UUID fundId, UUID userId, MemberStatus status);

    List<GroupMember> findByFundIdAndStatus(UUID fundId, MemberStatus status);

    List<GroupMember> findByFundId(UUID fundId);

    List<GroupMember> findByUserIdAndStatus(UUID userId, MemberStatus status);

    long countByFundIdAndStatus(UUID fundId, MemberStatus status);

    boolean existsByFundIdAndUserIdAndStatus(UUID fundId, UUID userId, MemberStatus status);
}
