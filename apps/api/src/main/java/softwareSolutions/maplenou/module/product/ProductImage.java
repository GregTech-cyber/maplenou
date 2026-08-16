package softwareSolutions.maplenou.module.product;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UuidGenerator;

import java.util.UUID;

@Entity
@Table(name = "PRODUCT_IMAGES")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ProductImage {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "product_id", nullable = false)
    private @Getter @Setter Product product;

    @Column(nullable = false)
    private @Getter @Setter String url;

    /** Identifiant public Cloudinary, utile pour la suppression */
    @Column(name = "cloudinary_public_id")
    private @Getter @Setter String cloudinaryPublicId;

    @Column(name = "is_primary", nullable = false)
    @Builder.Default
    private @Getter @Setter boolean primary = false;
}
