package softwareSolutions.maplenou.module.order.payment;

import softwareSolutions.maplenou.common.enums.PaymentStatus;
import lombok.Builder;
import lombok.Getter;

@Getter
@Builder
public class PaymentResult {
    private @Getter PaymentStatus status;
    private @Getter String providerReference;
    private @Getter String redirectUrl;
    private @Getter String rawResponse;   // JSON brut pour TRANSACTIONS.provider_response
    private @Getter String errorMessage;
}
