package softwareSolutions.maplenou.module.product;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Repository Spring Data JPA pour l'entité ProductImage.
 * Gère les images des produits stockées sur Cloudinary.
 */
@Repository
public interface ProductImageRepository extends JpaRepository<ProductImage, UUID> {

    List<ProductImage> findByProductId(UUID productId);

    Optional<ProductImage> findByProductIdAndPrimaryTrue(UUID productId);

    /**
     * Retire le flag "primary" de toutes les images d'un produit.
     * Appelé avant de définir une nouvelle image principale.
     */
    @Modifying
    @Query("UPDATE ProductImage pi SET pi.primary = false WHERE pi.product.id = :productId")
    void resetPrimaryFlag(@Param("productId") UUID productId);

    /**
     * Supprime toutes les images d'un produit (cascade Cloudinary gérée au niveau service)
     */
    void deleteAllByProductId(UUID productId);
}