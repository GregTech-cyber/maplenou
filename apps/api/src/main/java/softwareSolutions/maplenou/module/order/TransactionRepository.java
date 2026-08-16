package softwareSolutions.maplenou.module.order;

import softwareSolutions.maplenou.common.enums.PaymentMethod;
import softwareSolutions.maplenou.common.enums.PaymentStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface TransactionRepository extends JpaRepository<Transaction, UUID> {

    List<Transaction> findByOrderIdOrderByCreatedAtDesc(UUID orderId);

    /** Récupère la dernière transaction réussie d'une commande */
    Optional<Transaction> findFirstByOrderIdAndStatusOrderByCreatedAtDesc(
            UUID orderId, PaymentStatus status
    );

    /** Retrouve une transaction par la référence du prestataire (webhook) */
    Optional<Transaction> findByProviderReference(String providerReference);

    @Query("""
        SELECT t FROM Transaction t
        WHERE (:status IS NULL OR t.status = :status)
          AND (:method IS NULL OR t.method = :method)
        ORDER BY t.createdAt DESC
    """)
    Page<Transaction> findWithFilters(
            @Param("status") PaymentStatus status,
            @Param("method") PaymentMethod method,
            Pageable pageable
    );

    @Query("SELECT SUM(t.amount) FROM Transaction t WHERE t.status = 'SUCCESS'")
    Optional<BigDecimal> sumCompletedAmount();

    @Query("""
        SELECT SUM(t.amount) FROM Transaction t
        WHERE t.status = 'SUCCESS'
          AND t.createdAt >= DATE_TRUNC('month', CURRENT_TIMESTAMP)
    """)
    Optional<BigDecimal> sumCompletedAmountThisMonth();

    @Query("SELECT SUM(t.amount) FROM Transaction t WHERE t.status = 'SUCCESS' AND YEAR(t.createdAt) = :year AND MONTH(t.createdAt) = :month")
    Optional<BigDecimal> sumCompletedByMonth(@Param("year") int year, @Param("month") int month);
}
