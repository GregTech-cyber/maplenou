package softwareSolutions.maplenou.module.order.payment;

import softwareSolutions.maplenou.common.enums.PaymentMethod;
import softwareSolutions.maplenou.common.enums.PaymentStatus;
import com.stripe.Stripe;
import com.stripe.exception.StripeException;
import com.stripe.model.PaymentIntent;
import com.stripe.param.PaymentIntentCreateParams;
import jakarta.annotation.PostConstruct;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/**
 * Implémentation Stripe pour les paiements par carte bancaire.
 * <p>
 * Flux Stripe sur mobile Flutter :
 * 1. Le backend crée un PaymentIntent → retourne client_secret dans redirectUrl
 * 2. L'app Flutter utilise le SDK Stripe Flutter pour afficher la feuille de paiement
 * 3. Stripe notifie le backend via webhook (POST /api/payments/webhook/stripe)
 * <p>
 * Configuration requise dans application.yml :
 * payment.stripe.secret-key=${STRIPE_SECRET_KEY}
 */
@Slf4j
@Component
public class StripeGateway implements PaymentGateway {

    @Value("${payment.stripe.secret-key}")
    private String secretKey;

    @PostConstruct
    public void init() {
        Stripe.apiKey = secretKey;
    }

    @Override
    public PaymentMethod getMethod() {
        return PaymentMethod.STRIPE;
    }

    /**
     * Crée un Stripe PaymentIntent.
     * Le client_secret est retourné dans redirectUrl — le SDK Flutter l'utilise
     * pour afficher la feuille de paiement native.
     */
    @Override
    public PaymentResult initiate(PaymentRequest request) {
        try {
            // Stripe travaille en centimes (ou sous-unités) — XOF est 0-décimal
            long amountInSmallestUnit = request.getCurrency().equals("XOF")
                    ? request.getAmount().longValue()
                    : request.getAmount().multiply(java.math.BigDecimal.valueOf(100)).longValue();

            PaymentIntentCreateParams params = PaymentIntentCreateParams.builder()
                    .setAmount(amountInSmallestUnit)
                    .setCurrency(request.getCurrency().toLowerCase())
                    .setDescription(request.getDescription())
                    .setReceiptEmail(request.getCustomerEmail())
                    .putMetadata("order_id", request.getOrderId().toString())
                    .build();

            PaymentIntent intent = PaymentIntent.create(params);

            log.info("Stripe PaymentIntent créé : {} pour commande {}",
                    intent.getId(), request.getOrderId());

            return PaymentResult.builder()
                    .status(PaymentStatus.PENDING)
                    .providerReference(intent.getId())
                    .redirectUrl(intent.getClientSecret()) // utilisé comme client_secret Flutter
                    .rawResponse(intent.toJson())
                    .build();

        } catch (StripeException e) {
            log.error("Erreur Stripe initiate : {}", e.getMessage(), e);
            return PaymentResult.builder()
                    .status(PaymentStatus.FAILED)
                    .errorMessage(e.getMessage())
                    .build();
        }
    }

    /**
     * Vérifie le statut d'un PaymentIntent Stripe.
     */
    @Override
    public PaymentResult verify(String providerReference) {
        try {
            PaymentIntent intent = PaymentIntent.retrieve(providerReference);

            PaymentStatus status = switch (intent.getStatus()) {
                case "succeeded" -> PaymentStatus.SUCCESS;
                case "canceled" -> PaymentStatus.FAILED;
                case "requires_payment_method",
                     "requires_confirmation",
                     "requires_action",
                     "processing" -> PaymentStatus.PENDING;
                default -> PaymentStatus.PENDING;
            };

            return PaymentResult.builder()
                    .status(status)
                    .providerReference(providerReference)
                    .rawResponse(intent.toJson())
                    .build();

        } catch (StripeException e) {
            log.error("Erreur Stripe verify : {}", e.getMessage(), e);
            return PaymentResult.builder()
                    .status(PaymentStatus.FAILED)
                    .errorMessage(e.getMessage())
                    .build();
        }
    }
}
