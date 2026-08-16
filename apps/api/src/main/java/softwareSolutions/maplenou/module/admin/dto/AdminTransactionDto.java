package softwareSolutions.maplenou.module.admin.dto;

import softwareSolutions.maplenou.common.enums.PaymentMethod;
import softwareSolutions.maplenou.common.enums.PaymentStatus;
import softwareSolutions.maplenou.module.order.Transaction;
import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

@Getter
@Builder
public class AdminTransactionDto {

    private final UUID id;
    private final UUID              orderId;
    private final BigDecimal amount;
    private final PaymentMethod method;
    private final PaymentStatus status;
    private final String            providerReference;
    private final LocalDateTime createdAt;

    public static AdminTransactionDto from(Transaction t) {
        return AdminTransactionDto.builder()
                .id(t.getId())
                .orderId(t.getOrder().getId())
                .amount(t.getAmount())
                .method(t.getMethod())
                .status(t.getStatus())
                .providerReference(t.getProviderReference())
                .createdAt(t.getCreatedAt())
                .build();
    }
}

