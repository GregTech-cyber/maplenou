package softwareSolutions.maplenou.common.enums;

public enum ProductStatus {

    DRAFT,      // Brouillon – le vendeur n'a pas encore terminé la saisie
    PENDING,    // En attente de validation (auto ou admin)
    APPROVED,   // Approuvé – visible dans le catalogue public
    REJECTED,   // Rejeté – définitivement refusé (mots interdits ou décision admin)
    SUSPENDED,  // Suspendu – temporairement retiré (signalements, décision admin)
    OUT_OF_STOCK // Rupture de stock – masqué du catalogue mais pas supprimé
}