package softwareSolutions.maplenou.module.order.dto;

import softwareSolutions.maplenou.common.enums.PaymentStatus;
import lombok.Builder;
import lombok.Getter;

import java.util.UUID;

/**
 * Réponse après initiation du paiement
 */
@Getter
@Builder
public class PaymentInitResponse {
    private @Getter UUID orderId;
    private @Getter String providerReference;
    /**
     * FedaPay  → URL de redirection vers la page de paiement opérateur
     * Stripe   → client_secret à passer au SDK Flutter
     */
    private @Getter String redirectUrlOrClientSecret;
    private @Getter PaymentStatus status;
}
