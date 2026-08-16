package softwareSolutions.maplenou.common.enums;

public enum NotificationType {

    // Commandes — côté acheteur
    ORDER_PLACED,           // Commande passée avec succès
    ORDER_CONFIRMED,        // Paiement confirmé
    ORDER_SHIPPED,          // Commande expédiée
    ORDER_DELIVERED,        // Commande livrée
    ORDER_CANCELLED,        // Commande annulée

    // Boutique — côté vendeur
    NEW_ORDER_RECEIVED,     // Nouveau client a commandé
    PRODUCT_LOW_STOCK,
    PRODUCT_APPROVED,
    PRODUCT_REJECTED,// Stock faible (seuil configurable)
    SHOP_APPROVED,          // Boutique approuvée par un admin
    SHOP_SUSPENDED,         // Boutique suspendue
    SHOP_REJECTED,          // Boutique rejetée par un admin

    // Paiement
    PAYMENT_SUCCESS,        // Paiement réussi
    PAYMENT_FAILED,         // Paiement échoué

    // Système
    PROMOTION,              // Offre promotionnelle
    PRODUCT_STATUS_CHANGED, SYSTEM                  // Message administratif général
}
