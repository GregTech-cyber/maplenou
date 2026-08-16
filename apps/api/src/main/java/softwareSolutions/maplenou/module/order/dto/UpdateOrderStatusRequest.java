package softwareSolutions.maplenou.module.order.dto;

import softwareSolutions.maplenou.common.enums.OrderStatus;
import jakarta.validation.constraints.NotNull;
import lombok.*;

/**
 * Mise à jour du statut d'une commande (vendeur ou admin)
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class UpdateOrderStatusRequest {

    @NotNull(message = "Le statut est requis")
    private @Getter @Setter OrderStatus status;
}
