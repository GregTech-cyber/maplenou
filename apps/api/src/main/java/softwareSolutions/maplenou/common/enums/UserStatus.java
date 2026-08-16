package softwareSolutions.maplenou.common.enums;

/**
 * Statut du compte utilisateur.
 * <p>
 * ACTIVE    → compte actif, accès normal à la plateforme
 * INACTIVE  → compte créé mais non encore activé (ex: vérification e-mail en attente)
 * SUSPENDED → compte suspendu par un admin (comportement suspect, fraude...)
 * Un utilisateur suspendu ne peut plus se connecter.
 */
public enum UserStatus {
    ACTIVE,
    INACTIVE,
    SUSPENDED
}