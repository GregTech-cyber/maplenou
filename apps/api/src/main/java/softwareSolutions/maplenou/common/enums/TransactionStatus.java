package softwareSolutions.maplenou.common.enums;

/**
 * Statut d'une transaction de paiement.
 * <p>
 * PENDING   → transaction initiée, en attente de confirmation du prestataire
 * COMPLETED → paiement reçu et confirmé
 * FAILED    → paiement échoué (fonds insuffisants, timeout, erreur technique)
 * REFUNDED  → montant remboursé à l'acheteur
 */
public enum TransactionStatus {
    PENDING,
    COMPLETED,
    FAILED,
    REFUNDED
}