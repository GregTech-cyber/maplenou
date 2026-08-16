package softwareSolutions.maplenou.module.order.dto;

import softwareSolutions.maplenou.common.enums.PaymentMethod;
import softwareSolutions.maplenou.common.enums.PaymentStatus;
import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Résumé d'une transaction (pour historique)
 */
@Getter
@Builder
public class TransactionDto {
    private @Getter UUID id;
    private @Getter BigDecimal amount;
    private @Getter PaymentMethod method;
    private @Getter PaymentStatus status;
    private @Getter String providerReference;
    private @Getter LocalDateTime createdAt;
}
