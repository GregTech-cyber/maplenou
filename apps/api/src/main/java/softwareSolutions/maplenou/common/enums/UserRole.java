package softwareSolutions.maplenou.common.enums;

/**
 * Rôles des utilisateurs de la plateforme.
 * <p>
 * BUYER  → acheteur : peut parcourir le catalogue, passer commande, laisser des avis
 * SELLER → vendeur  : peut créer une boutique, gérer ses produits et commandes reçues
 * ADMIN  → admin    : accès complet, gestion des boutiques et supervision globale
 * <p>
 * Utilisé dans Spring Security sous la forme "ROLE_BUYER", "ROLE_SELLER", "ROLE_ADMIN"
 * via UserPrincipal.fromUser() → new SimpleGrantedAuthority("ROLE_" + role.name())
 */
public enum UserRole {
    BUYER,
    SELLER,
    ADMIN
}