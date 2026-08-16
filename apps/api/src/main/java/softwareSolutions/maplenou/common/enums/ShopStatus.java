package softwareSolutions.maplenou.common.enums;

/**
 * Statut d'une boutique vendeur.
 * <p>
 * PENDING  → boutique créée, en attente de validation par un admin
 * (non visible publiquement, produits non accessibles)
 * ACTIVE   → boutique validée et visible publiquement
 * CLOSED   → boutique fermée (décision du vendeur ou de l'admin)
 * Les commandes en cours restent accessibles, aucune nouvelle commande possible.
 * <p>
 * Transitions autorisées (validées dans ShopService) :
 * PENDING  → ACTIVE  (validation admin)
 * PENDING  → CLOSED  (refus admin ou abandon vendeur)
 * ACTIVE   → CLOSED  (fermeture)
 * CLOSED   → ACTIVE  (réouverture admin)
 */
public enum ShopStatus {
    PENDING,
    APPROVED,
    SUSPENDED,
    REJECTED
}