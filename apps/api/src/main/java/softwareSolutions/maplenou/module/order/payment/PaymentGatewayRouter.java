package softwareSolutions.maplenou.module.order.payment;

import softwareSolutions.maplenou.common.enums.PaymentMethod;
import softwareSolutions.maplenou.common.exception.BusinessException;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Router qui sélectionne la bonne implémentation de PaymentGateway
 * selon la méthode de paiement demandée.
 */
@Component
@RequiredArgsConstructor
public class PaymentGatewayRouter {

    private final Map<PaymentMethod, PaymentGateway> gateways;

    @Autowired
    public PaymentGatewayRouter(List<PaymentGateway> gatewayList) {
        this.gateways = gatewayList.stream()
                .collect(Collectors.toMap(PaymentGateway::getMethod, Function.identity()));
    }

    public PaymentGateway resolve(PaymentMethod method) {
        PaymentGateway gateway = gateways.get(method);
        if (gateway == null) {
            throw new BusinessException(
                    "Méthode de paiement non supportée : " + method
            );
        }
        return gateway;
    }
}
