package softwareSolutions.maplenou.module.admin.dto;

import softwareSolutions.maplenou.common.enums.OrderStatus;
import softwareSolutions.maplenou.module.order.Order;
import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

@Getter
@Builder
public class AdminOrderDto {

    private final UUID id;
    private final UUID          buyerId;
    private final String        buyerName;
    private final String        buyerEmail;
    private final OrderStatus status;
    private final BigDecimal totalAmount;
    private final String        shippingAddress;
    private final String        note;
    private final int           itemCount;
    private final LocalDateTime createdAt;
    private final LocalDateTime updatedAt;

    public static AdminOrderDto from(Order o) {
        return AdminOrderDto.builder()
                .id(o.getId())
                .buyerId(o.getBuyer().getId())
                .buyerName(o.getBuyer().getName())
                .buyerEmail(o.getBuyer().getEmail())
                .status(o.getStatus())
                .totalAmount(o.getTotalAmount())
                .shippingAddress(o.getShippingAddress())
                .note(o.getNote())
                .itemCount(o.getItems() != null ? o.getItems().size() : 0)
                .createdAt(o.getCreatedAt())
                .updatedAt(o.getUpdatedAt())
                .build();
    }
}


