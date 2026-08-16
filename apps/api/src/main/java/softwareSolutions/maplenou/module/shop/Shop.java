package softwareSolutions.maplenou.module.shop;

import softwareSolutions.maplenou.common.enums.ShopStatus;
import softwareSolutions.maplenou.module.user.User;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UuidGenerator;

import java.time.LocalDateTime;
import java.util.UUID;

@Entity
@Table(name = "SHOPS")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Shop {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    /** Propriétaire de la boutique — doit avoir le rôle SELLER */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "seller_id", nullable = false)
    private @Getter @Setter User seller;

    @Column(nullable = false)
    private @Getter @Setter String name;

    @Column(columnDefinition = "TEXT")
    private @Getter @Setter String description;

    @Column(name = "logo_url")
    private @Getter @Setter String logoUrl;

    @Column(name = "banner_url")
    private @Getter @Setter String bannerUrl;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private @Getter @Setter ShopStatus status = ShopStatus.PENDING;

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