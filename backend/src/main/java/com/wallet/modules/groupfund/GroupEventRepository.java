package com.wallet.modules.groupfund;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface GroupEventRepository extends JpaRepository<GroupEvent, Long> {

    List<GroupEvent> findByFundIdOrderByCreatedAtDesc(UUID fundId);
}
