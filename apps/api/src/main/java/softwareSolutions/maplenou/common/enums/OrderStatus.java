package softwareSolutions.maplenou.common.enums;

public enum OrderStatus {
    PENDING,       // Commande créée, en attente de paiement
    CONFIRMED,     // Paiement confirmé
    PROCESSING,    // En cours de préparation
    SHIPPED,       // Expédiée
    DELIVERED,     // Livrée
    CANCELLED,     // Annulée
    REFUNDED       // Remboursée
}
