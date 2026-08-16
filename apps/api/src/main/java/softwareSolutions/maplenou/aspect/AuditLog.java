package softwareSolutions.maplenou.aspect;

import softwareSolutions.maplenou.module.user.User;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UuidGenerator;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Entité représentant une entrée dans le journal d'audit.
 * Correspond à la table AUDIT_LOGS définie dans le schéma SQL.
 *
 * Chaque action sensible sur la plateforme (création commande,
 * modification produit, changement statut boutique, etc.)
 * génère une ligne dans cette table via AuditAspect.
 */
@Entity
@Table(name = "AUDIT_LOGS", indexes = {
        @Index(name = "idx_audit_logs_user_id",  columnList = "user_id"),
        @Index(name = "idx_audit_logs_entity",   columnList = "entity_type, entity_id"),
        @Index(name = "idx_audit_logs_created",  columnList = "created_at")
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AuditLog {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    /** Utilisateur qui a effectué l'action (null si non authentifié) */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id")
    private @Getter @Setter User user;

    /** Action effectuée — ex: ORDER_CREATED, PRODUCT_UPDATED, SHOP_SUSPENDED */
    @Column(nullable = false, length = 100)
    private @Getter @Setter String action;

    /** Type de l'entité concernée — ex: "Order", "Product", "Shop" */
    @Column(name = "entity_type", length = 100)
    private @Getter @Setter String entityType;

    /** ID de l'entité concernée */
    @Column(name = "entity_id")
    private @Getter @Setter UUID entityId;

    /** Détails sérialisés (arguments de la méthode, contexte) */
    @Column(columnDefinition = "TEXT")
    private @Getter @Setter String details;

    /** Adresse IP du client */
    @Column(name = "ip_address", length = 45)
    private @Getter @Setter String ipAddress;

    @Column(name = "created_at", updatable = false)
    private @Getter @Setter LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        this.createdAt = LocalDateTime.now();
    }
}
