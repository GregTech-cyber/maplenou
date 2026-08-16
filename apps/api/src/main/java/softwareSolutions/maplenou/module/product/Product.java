package softwareSolutions.maplenou.module.product;

import softwareSolutions.maplenou.common.enums.ProductStatus;
import softwareSolutions.maplenou.module.category.Category;
import softwareSolutions.maplenou.module.shop.Shop;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UuidGenerator;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Entity
@Table(name = "PRODUCTS")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Product {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "shop_id", nullable = false)
    private @Getter @Setter Shop shop;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "category_id", nullable = false)
    private @Getter @Setter Category category;

    @Column(nullable = false)
    private @Getter @Setter String name;

    @Column(columnDefinition = "TEXT")
    private @Getter @Setter String description;

    @Column(nullable = false, precision = 10, scale = 2)
    private @Getter @Setter BigDecimal price;

    /** Prix promotionnel — null si aucune promotion en cours */
    @Column(name = "discount_price", precision = 10, scale = 2)
    private @Getter @Setter BigDecimal discountPrice;

    @Column(name = "stock_quantity", nullable = false)
    @Builder.Default
    private @Getter @Setter Integer stockQuantity = 0;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private @Getter @Setter ProductStatus status = ProductStatus.DRAFT;

    /** Images du produit — supprimées en cascade si le produit est supprimé */
    @OneToMany(
            mappedBy     = "product",
            cascade      = CascadeType.ALL,
            orphanRemoval = true,
            fetch        = FetchType.LAZY
    )
    @Builder.Default
    private @Getter @Setter List<ProductImage> images = new ArrayList<>();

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

    /** Retourne le prix effectif (promotionnel si disponible, sinon normal) */
    public BigDecimal getEffectivePrice() {
        return (discountPrice != null) ? discountPrice : price;
    }

    /** Retourne l'image principale ou null si le produit n'en a pas */
    public ProductImage getPrimaryImage() {
        return images.stream()
                .filter(ProductImage::isPrimary)
                .findFirst()
                .orElse(images.isEmpty() ? null : images.get(0));
    }
}