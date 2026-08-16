package softwareSolutions.maplenou.module.notification;

import softwareSolutions.maplenou.common.enums.NotificationType;
import softwareSolutions.maplenou.module.user.User;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UuidGenerator;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Entité représentant une notification persistée en base.
 * <p>
 * Chaque notification est envoyée par push (FCM) ET stockée en base
 * pour être consultable dans le centre de notifications in-app.
 * <p>
 * entityType + entityId permettent au client Flutter de naviguer
 * vers la bonne page (ex: entityType=ORDER → ouvrir l'écran commande entityId).
 */
@Entity
@Table(name = "NOTIFICATIONS", indexes = {
        @Index(name = "idx_notifications_user_unread", columnList = "user_id, is_read")
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Notification {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id", nullable = false)
    private  @Getter @Setter User user;

    @Column(nullable = false, length = 255)
    private  @Getter @Setter String title;

    @Column(nullable = false, columnDefinition = "TEXT")
    private  @Getter @Setter String body;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 30)
    private  @Getter @Setter NotificationType type;

    /**
     * Type de l'entité concernée — permet la navigation in-app (ex: "ORDER")
     */
    @Column(name = "entity_type", length = 50)
    private  @Getter @Setter String entityType;

    /**
     * ID de l'entité concernée — ex: orderId, productId
     */
    @Column(name = "entity_id")
    private  @Getter @Setter UUID entityId;

    @Column(name = "is_read", nullable = false)
    @Builder.Default
    private  @Getter @Setter boolean read = false;

    @Column(name = "created_at", updatable = false)
    private  @Getter @Setter LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        this.createdAt = LocalDateTime.now();
    }
}
