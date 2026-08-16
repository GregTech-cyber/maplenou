package softwareSolutions.maplenou.module.order;

import softwareSolutions.maplenou.module.product.Product;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UuidGenerator;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Ligne de commande.
 * unit_price est un snapshot du prix effectif au moment de la commande
 * (prix promo s'il existait, sinon prix normal).
 * Ce snapshot est immutable — les modifications ultérieures du produit
 * n'affectent pas les commandes passées.
 */
@Entity
@Table(name = "ORDER_ITEMS")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class OrderItem {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "order_id", nullable = false)
    private @Getter @Setter Order order;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "product_id", nullable = false)
    private @Getter @Setter Product product;

    @Column(nullable = false)
    private @Getter @Setter Integer quantity;

    /** Prix unitaire figé au moment de la commande */
    @Column(name = "unit_price", nullable = false, precision = 10, scale = 2)
    private @Getter @Setter BigDecimal unitPrice;

    /** Sous-total calculé : quantity × unit_price */
    public BigDecimal getSubtotal() {
        return unitPrice.multiply(BigDecimal.valueOf(quantity));
    }
}