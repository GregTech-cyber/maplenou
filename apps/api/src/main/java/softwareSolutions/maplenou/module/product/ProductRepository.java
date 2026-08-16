package softwareSolutions.maplenou.module.product;

import softwareSolutions.maplenou.common.enums.ProductStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

@Repository
public interface ProductRepository extends JpaRepository<Product, UUID> {

    List<Product> findByStatusAndCreatedAtBefore(ProductStatus status, LocalDateTime dateTime);
    /**
     * Catalogue public paginé avec recherche textuelle optionnelle.
     * Filtre sur les produits ACTIVE uniquement.
     *
     * @param keyword  mot-clé de recherche (null = tous les produits)
     * @param pageable tri et pagination
     */
    @Query("""
                SELECT p FROM Product p
                WHERE p.status = 'APPROVED'
                  AND (:keyword IS NULL
                       OR LOWER(p.name) LIKE LOWER(CONCAT('%', CAST(:keyword AS text), '%'))
                       OR LOWER(p.description) LIKE LOWER(CONCAT('%', CAST(:keyword AS text), '%')))
            """)
    Page<Product> findAllActive(@Param("keyword") String keyword, Pageable pageable);

    /**
     * Produits actifs filtrés par catégorie.
     */
    @Query("""
                SELECT p FROM Product p
                WHERE p.status = 'APPROVED'
                  AND p.category.id = :categoryId
            """)
    Page<Product> findActiveByCategory(
            @Param("categoryId") UUID categoryId,
            Pageable pageable
    );

    /**
     * Tous les produits d'une boutique (tous statuts — usage vendeur/admin).
     */
    Page<Product> findByShopId(UUID shopId, Pageable pageable);

    /**
     * Produits actifs d'une boutique (usage public).
     */
    Page<Product> findByShopIdAndStatus(UUID shopId, ProductStatus status, Pageable pageable);

    /**
     * Vérifie qu'un produit appartient à la boutique d'un vendeur donné.
     * Utilisé pour contrôler les autorisations avant modification.
     */
    @Query("""
                SELECT COUNT(p) > 0 FROM Product p
                WHERE p.id = :productId
                  AND p.shop.seller.id = :sellerId
            """)
    boolean existsByIdAndSellerId(
            @Param("productId") UUID productId,
            @Param("sellerId") UUID sellerId
    );

    @Query("""
    SELECT p FROM Product p
    WHERE (:status IS NULL OR p.status = :status)
      AND (:keyword IS NULL 
           OR LOWER(CAST(p.name AS text)) LIKE LOWER(CONCAT('%', CAST(:keyword AS text), '%'))
           OR LOWER(CAST(p.description AS text)) LIKE LOWER(CONCAT('%', CAST(:keyword AS text), '%')))
    ORDER BY p.createdAt DESC
""")
    Page<Product> findAllForAdmin(
            @Param("status") ProductStatus status,
            @Param("keyword") String keyword,
            Pageable pageable
    );
}