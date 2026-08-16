package softwareSolutions.maplenou.module.order.dto;

import softwareSolutions.maplenou.common.enums.PaymentMethod;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.*;

/**
 * Passer une commande depuis le panier
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PlaceOrderRequest {

    @NotBlank(message = "L'adresse de livraison est requise")
    private @Getter
    @Setter String shippingAddress;

    @NotNull(message = "La méthode de paiement est requise")
    private @Getter
    @Setter PaymentMethod paymentMethod;

    /**
     * Numéro de téléphone mobile — obligatoire pour T-Money et Flooz
     */
    private @Getter
    @Setter String phoneNumber;

    private @Getter
    @Setter String note;
}