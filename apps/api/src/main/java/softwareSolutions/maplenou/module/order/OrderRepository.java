package softwareSolutions.maplenou.module.order;

import softwareSolutions.maplenou.common.enums.OrderStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface OrderRepository extends JpaRepository<Order, UUID> {

    Page<Order> findByBuyerIdOrderByCreatedAtDesc(UUID buyerId, Pageable pageable);

    @Query("""
        SELECT DISTINCT o FROM Order o
        JOIN o.items i
        WHERE i.product.shop.seller.id = :sellerId
        ORDER BY o.createdAt DESC
    """)
    Page<Order> findOrdersBySellerId(@Param("sellerId") UUID sellerId, Pageable pageable);

    Page<Order> findByStatusOrderByCreatedAtDesc(OrderStatus status, Pageable pageable);

    @Query("""
        SELECT o FROM Order o
        LEFT JOIN FETCH o.items i
        LEFT JOIN FETCH i.product
        WHERE o.id = :orderId
    """)
    Optional<Order> findByIdWithItems(@Param("orderId") UUID orderId);

    Page<Order> findByStatus(OrderStatus status, Pageable pageable);

    @Query("SELECT COUNT(o) FROM Order o WHERE o.createdAt >= DATE_TRUNC('month', CURRENT_TIMESTAMP)")
    long countThisMonth();

    @Query("SELECT t.providerReference FROM Transaction t JOIN t.order o WHERE o.id = :orderId")
    Optional<String> findProviderReferenceById(@Param("orderId") UUID orderId);

    // ── Admin : toutes les commandes avec items chargés (évite lazy loading) ──

    @Query("""
        SELECT DISTINCT o FROM Order o
        LEFT JOIN FETCH o.items i
        WHERE (:status IS NULL OR o.status = :status)
        ORDER BY o.createdAt DESC
    """)
    Page<Order> findAllWithItemsAndStatus(
            @Param("status") OrderStatus status,
            Pageable pageable
    );

    @Query("""
    SELECT o FROM Order o
    LEFT JOIN FETCH o.items i
    LEFT JOIN FETCH i.product p
    LEFT JOIN FETCH p.shop s
    LEFT JOIN FETCH s.seller
    LEFT JOIN FETCH o.buyer
    WHERE o.status = :status
    AND o.createdAt < :threshold
""")
    List<Order> findByStatusAndCreatedAtBefore(
            @Param("status") OrderStatus status,
            @Param("threshold") LocalDateTime threshold
    );
}