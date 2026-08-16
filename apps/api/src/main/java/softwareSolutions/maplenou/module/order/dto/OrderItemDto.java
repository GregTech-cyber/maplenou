package softwareSolutions.maplenou.module.order.dto;

import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Ligne de commande
 */
@Getter
@Builder
public class OrderItemDto {
    private @Getter UUID id;
    private @Getter UUID productId;
    private @Getter String productName;
    private @Getter Integer quantity;
    private @Getter BigDecimal unitPrice;
    private @Getter BigDecimal subtotal;
}
