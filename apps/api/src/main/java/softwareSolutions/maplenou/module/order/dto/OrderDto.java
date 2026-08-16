package softwareSolutions.maplenou.module.order.dto;

import softwareSolutions.maplenou.common.enums.OrderStatus;
import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

/**
 * Commande complète
 */
@Getter
@Builder
public class OrderDto {
    private @Getter UUID id;
    private @Getter OrderStatus status;
    private @Getter BigDecimal totalAmount;
    private @Getter String shippingAddress;
    private @Getter String note;
    private @Getter List<OrderItemDto> items;
    private @Getter LocalDateTime createdAt;
    private @Getter LocalDateTime updatedAt;
}
