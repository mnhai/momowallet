package com.wallet.modules.groupfund;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface GroupFundRepository extends JpaRepository<GroupFund, UUID> {

    Optional<GroupFund> findByGroupCode(String groupCode);

    boolean existsByGroupCode(String groupCode);

    @Query("SELECT COUNT(f) > 0 FROM GroupFund f WHERE LOWER(f.name) = LOWER(:name) AND f.status = com.wallet.modules.groupfund.GroupStatus.ACTIVE")
    boolean existsActiveByName(@Param("name") String name);

    @Query("SELECT COUNT(f) > 0 FROM GroupFund f WHERE LOWER(f.name) = LOWER(:name) AND f.status = com.wallet.modules.groupfund.GroupStatus.ACTIVE AND f.id <> :excludeId")
    boolean existsActiveByNameAndIdNot(@Param("name") String name, @Param("excludeId") UUID excludeId);
}
