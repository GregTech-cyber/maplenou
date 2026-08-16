package softwareSolutions.maplenou.module.order.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import lombok.*;

import java.util.UUID;

/**
 * Ajouter ou mettre à jour un item dans le panier
 */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AddToCartRequest {

    @NotNull(message = "L'identifiant du produit est requis")
    private @Getter
    @Setter UUID productId;

    @NotNull(message = "La quantité est requise")
    @Min(value = 1, message = "La quantité doit être au moins 1")
    @Max(value = 99, message = "La quantité ne peut pas dépasser 99")
    private @Getter
    @Setter Integer quantity;
}
