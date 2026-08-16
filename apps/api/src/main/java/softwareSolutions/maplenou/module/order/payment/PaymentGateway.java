package softwareSolutions.maplenou.module.order.payment;

import softwareSolutions.maplenou.common.enums.PaymentMethod;

/**
 * Contrat commun à toutes les passerelles de paiement.
 * Pattern Strategy : OrderService parle uniquement à cette interface,
 * jamais aux implémentations directement.
 */
public interface PaymentGateway {

    /**
     * Identifiant de la méthode gérée par cette implémentation
     */
    PaymentMethod getMethod();

    /**
     * Initie un paiement et retourne le résultat normalisé.
     * Pour FedaPay : crée la transaction et retourne une redirectUrl.
     * Pour Stripe  : crée un PaymentIntent et retourne le client_secret.
     */
    PaymentResult initiate(PaymentRequest request);

    /**
     * Vérifie le statut d'une transaction côté prestataire.
     * Appelé depuis le webhook ou en polling.
     */
    PaymentResult verify(String providerReference);
}
