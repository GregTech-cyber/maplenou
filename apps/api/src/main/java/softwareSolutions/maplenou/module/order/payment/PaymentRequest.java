package softwareSolutions.maplenou.module.order.payment;

import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Requête de paiement normalisée passée à n'importe quelle implémentation.
 */
@Getter
@Builder
public class PaymentRequest {
    private @Getter UUID orderId;
    private @Getter BigDecimal amount;
    private @Getter String currency;       // "XOF" pour T-Money/Flooz, "EUR"/"USD" pour Stripe
    private @Getter String customerEmail;
    private @Getter String customerPhone;  // Requis pour FedaPay (T-Money / Flooz)
    private @Getter String description;
    private @Getter String callbackUrl;    // URL de retour après paiement (webapp)
    private @Getter String webhookUrl;     // URL de notification serveur à serveur
}