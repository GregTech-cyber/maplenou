package softwareSolutions.maplenou.module.order.dto;

import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Item du panier
 */
@Getter
@Builder
public class CartItemDto {
    private @Getter UUID id;
    private @Getter UUID productId;
    private @Getter String productName;
    private @Getter String productImageUrl;
    private @Getter BigDecimal unitPrice;      // prix effectif au moment de la lecture
    private @Getter Integer quantity;
    private @Getter BigDecimal subtotal;
}