package softwareSolutions.maplenou.aspect;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.UUID;

@Repository
public interface AuditLogRepository extends JpaRepository<AuditLog, UUID> {

    /** Historique d'audit d'un utilisateur */
    Page<AuditLog> findByUserIdOrderByCreatedAtDesc(UUID userId, Pageable pageable);

    /** Historique d'audit d'une entité spécifique (ex: toutes les actions sur une commande) */
    Page<AuditLog> findByEntityTypeAndEntityIdOrderByCreatedAtDesc(
            String entityType, UUID entityId, Pageable pageable
    );

    /** Logs entre deux dates — utile pour les rapports admin */
    Page<AuditLog> findByCreatedAtBetweenOrderByCreatedAtDesc(
            LocalDateTime from, LocalDateTime to, Pageable pageable
    );

    @Query("""
        SELECT a FROM AuditLog a
        WHERE (:action     IS NULL OR a.action     = :action)
          AND (:entityType IS NULL OR a.entityType = :entityType)
        ORDER BY a.createdAt DESC
    """)
    Page<AuditLog> findWithFilters(
            @Param("action")     String action,
            @Param("entityType") String entityType,
            Pageable pageable
    );
}
