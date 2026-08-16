package softwareSolutions.maplenou.module.category;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface CategoryRepository extends JpaRepository<Category, UUID> {

    // Recherche par slug (identifiant URL unique)
    Optional<Category> findBySlug(String slug);

    // Vérifie qu'un slug est déjà utilisé — utile à la création
    boolean existsBySlug(String slug);

    List<Category> findByParentIsNull();

    // Sous-catégories directes d'une catégorie parente
    List<Category> findByParentId(UUID parentId);

    /**
     * Arbre complet : catégories racines avec leurs enfants chargés.
     * Utilisé pour construire le menu de navigation du catalogue.
     * DISTINCT évite les doublons dus au JOIN FETCH.
     */
    @Query("""
                SELECT DISTINCT c FROM Category c
                LEFT JOIN FETCH c.children
                WHERE c.parent IS NULL
                ORDER BY c.name ASC
            """)
    List<Category> findAllWithChildren();
}
