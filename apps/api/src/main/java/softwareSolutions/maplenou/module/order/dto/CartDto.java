package softwareSolutions.maplenou.module.order.dto;

import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

/**
 * Panier complet
 */
@Getter
@Builder
public class CartDto {
    private @Getter UUID id;
    private @Getter List<CartItemDto> items;
    private @Getter BigDecimal total;
    private @Getter int itemCount;
}
