package softwareSolutions.maplenou.module.shop;

import softwareSolutions.maplenou.common.enums.ShopStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface ShopRepository extends JpaRepository<Shop, UUID> {

    Optional<Shop> findBySellerId(UUID sellerId);

    boolean existsByIdAndSellerId(UUID shopId, UUID sellerId);

    Page<Shop> findByStatus(ShopStatus status, Pageable pageable);

    long countByStatus(ShopStatus status);

    @Query("""
        SELECT s FROM Shop s
        WHERE (:status IS NULL OR s.status = :status)
          AND (:search IS NULL OR LOWER(s.name) LIKE LOWER(CONCAT('%',:search,'%')))
        ORDER BY s.createdAt DESC
    """)
    Page<Shop> findWithFilters(
            @Param("status") ShopStatus status,
            @Param("search") String     search,
            Pageable pageable
    );
}