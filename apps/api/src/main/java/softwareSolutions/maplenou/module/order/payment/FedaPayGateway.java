package softwareSolutions.maplenou.module.order.payment;

import org.springframework.web.client.RestTemplate;
import tools.jackson.databind.json.JsonMapper;
import softwareSolutions.maplenou.common.enums.PaymentMethod;
import softwareSolutions.maplenou.common.enums.PaymentStatus;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.*;
import org.springframework.stereotype.Component;

import java.util.HashMap;
import java.util.Map;

/**
 * Implémentation FedaPay pour T-Money et Flooz.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class FedaPayGateway implements PaymentGateway {

    @Value("${payment.fedapay.secret-key}")
    private String secretKey;

    @Value("${payment.fedapay.base-url}")
    private String baseUrl;

    private final RestTemplate restTemplate;
    private final JsonMapper jsonMapper;

    /**
     * Cette implémentation couvre les deux méthodes mobile-money.
     * Le router choisit le bon "medium" selon la méthode demandée.
     * On retourne TMONEY par défaut ici ; le router surcharge via getMethod(PaymentMethod).
     */
    @Override
    public PaymentMethod getMethod() {
        return PaymentMethod.TMONEY;
    }

    /**
     * Initie une transaction FedaPay.
     * <p>
     * Étapes :
     * 1. Crée la transaction (POST /v1/transactions)
     * 2. Génère un token de paiement (POST /v1/transactions/{id}/token)
     * 3. Retourne la redirectUrl vers laquelle rediriger le client
     */
    @Override
    public PaymentResult initiate(PaymentRequest request) {
        try {
            HttpHeaders headers = buildHeaders();

            // Étape 1 : construire le payload avec le numéro de téléphone
            Map<String, Object> customerData = new HashMap<>();
            customerData.put("email", request.getCustomerEmail());

            // ✅ Ajouter le numéro de téléphone s'il est présent
            if (request.getCustomerPhone() != null && !request.getCustomerPhone().isBlank()) {
                customerData.put("phone", Map.of("number", request.getCustomerPhone()));
            }

            Map<String, Object> txPayload = Map.of(
                    "description", request.getDescription(),
                    "amount", request.getAmount().intValue(),
                    "currency", Map.of("iso", request.getCurrency()),
                    "callback_url", request.getCallbackUrl(),
                    "customer", customerData
            );

            log.info("📤 FedaPay payload: {}", txPayload);

            ResponseEntity<Map> txResponse = restTemplate.exchange(
                    baseUrl + "/v1/transactions",
                    HttpMethod.POST,
                    new HttpEntity<>(txPayload, headers),
                    Map.class
            );

            Map txBody = txResponse.getBody();
            Map transaction = (Map) txBody.get("v1/transaction");
            String fedapayId = String.valueOf(transaction.get("id"));

            ResponseEntity<Map> tokenResponse = restTemplate.exchange(
                    baseUrl + "/v1/transactions/" + fedapayId + "/token",
                    HttpMethod.POST,
                    new HttpEntity<>(headers),
                    Map.class
            );

            Map tokenBody = tokenResponse.getBody();
            String redirectUrl = (String) tokenBody.get("url");

            log.info("🔥 [TEST PC] LIEN DE PAIEMENT SÉCURISÉ FEDAPAY : {}", redirectUrl);
            log.info("✅ FedaPay transaction créée : {} pour commande {}", fedapayId, request.getOrderId());

            return PaymentResult.builder()
                    .status(PaymentStatus.PENDING)
                    .providerReference(fedapayId)
                    .redirectUrl(redirectUrl) // Injecté ici pour remonter jusqu'à placeOrder
                    .rawResponse(jsonMapper.writeValueAsString(txBody))
                    .build();

        } catch (Exception e) {
            log.error("❌ Erreur FedaPay initiate : {}", e.getMessage(), e);
            return PaymentResult.builder()
                    .status(PaymentStatus.FAILED)
                    .errorMessage(e.getMessage())
                    .build();
        }
    }

    /**
     * Vérifie le statut d'une transaction FedaPay.
     * Appelé depuis le webhook ou le polling.
     */
    @Override
    public PaymentResult verify(String providerReference) {
        try {
            ResponseEntity<Map> response = restTemplate.exchange(
                    baseUrl + "/v1/transactions/" + providerReference,
                    HttpMethod.GET,
                    new HttpEntity<>(buildHeaders()),
                    Map.class
            );

            Map body = response.getBody();
            Map transaction = (Map) body.get("v1/transaction");
            String fedaStatus = (String) transaction.get("status");

            PaymentStatus status = switch (fedaStatus) {
                case "approved" -> PaymentStatus.SUCCESS;
                case "declined",
                     "canceled" -> PaymentStatus.FAILED;
                default -> PaymentStatus.PENDING;
            };

            return PaymentResult.builder()
                    .status(status)
                    .providerReference(providerReference)
                    .rawResponse(jsonMapper.writeValueAsString(body))
                    .build();

        } catch (Exception e) {
            log.error("Erreur FedaPay verify : {}", e.getMessage(), e);
            return PaymentResult.builder()
                    .status(PaymentStatus.FAILED)
                    .errorMessage(e.getMessage())
                    .build();
        }
    }

    private HttpHeaders buildHeaders() {
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        headers.setBearerAuth(secretKey);
        return headers;
    }
}
