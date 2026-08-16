package softwareSolutions.maplenou.module.user;

import softwareSolutions.maplenou.common.enums.UserRole;
import softwareSolutions.maplenou.common.enums.UserStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface UserRepository extends JpaRepository<User, UUID> {

    /**
     * Recherche un utilisateur par son adresse e-mail.
     * Utilisé par CustomUserDetailsService lors de l'authentification.
     */
    Optional<User> findByEmail(String email);

    /**
     * Vérifie si un e-mail est déjà utilisé.
     * Utilisé lors de l'inscription pour éviter les doublons.
     */
    boolean existsByEmail(String email);

    /**
     * Vérifie si un e-mail est déjà utilisé.
     * Utilisé lors de l'inscription pour éviter les doublons.
     */
    @Query("""
                SELECT u FROM User u
                WHERE (:role IS NULL OR u.role = :role)
                  AND (:status IS NULL OR u.status = :status)
                  AND (CAST(:search AS string) IS NULL 
                       OR LOWER(u.name) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%'))
                       OR LOWER(u.email) LIKE LOWER(CONCAT('%', CAST(:search AS string), '%')))
                ORDER BY u.createdAt DESC
            """)
    Page<User> findWithFilters(
            @Param("role") UserRole role,
            @Param("status") UserStatus status,
            @Param("search") String search,
            Pageable pageable
    );

    @Query("SELECT COUNT(u) FROM User u WHERE u.createdAt >= DATE_TRUNC('month', CURRENT_TIMESTAMP)")
    long countThisMonth();
}