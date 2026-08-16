package softwareSolutions.maplenou.module.order;

import softwareSolutions.maplenou.common.enums.OrderStatus;
import softwareSolutions.maplenou.module.user.User;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UuidGenerator;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/**
 * Commande passée par un acheteur.
 *
 * Cycle de vie du statut :
 *   PENDING → CONFIRMED (après paiement réussi)
 *           → CANCELLED (expiration ou abandon)
 *   CONFIRMED → PROCESSING → SHIPPED → DELIVERED
 *            → REFUNDED
 *
 * total_amount est calculé à la création et immutable ensuite
 * (snapshot des prix au moment de la commande).
 */
@Entity
@Table(name = "ORDERS")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Order {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id", nullable = false)
    private @Getter @Setter User buyer;

    @OneToMany(mappedBy = "order", cascade = CascadeType.ALL, orphanRemoval = true)
    @Builder.Default
    private @Getter @Setter List<OrderItem> items = new ArrayList<>();

    @Column(name = "total_amount", nullable = false, precision = 12, scale = 2)
    private @Getter @Setter BigDecimal totalAmount;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private @Getter @Setter OrderStatus status = OrderStatus.PENDING;

    @Column(name = "shipping_address", columnDefinition = "TEXT")
    private @Getter @Setter String shippingAddress;

    @Column(columnDefinition = "TEXT")
    private @Getter @Setter String note;

    @Column(name = "created_at", updatable = false)
    private @Getter @Setter LocalDateTime createdAt;

    @Column(name = "updated_at")
    private @Getter @Setter LocalDateTime updatedAt;

    @PrePersist
    protected void onCreate() {
        this.createdAt = LocalDateTime.now();
        this.updatedAt = LocalDateTime.now();
    }

    @PreUpdate
    protected void onUpdate() {
        this.updatedAt = LocalDateTime.now();
    }
}
