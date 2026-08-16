package softwareSolutions.maplenou.module.order;

import softwareSolutions.maplenou.aspect.Auditable;
import softwareSolutions.maplenou.common.enums.*;
import softwareSolutions.maplenou.common.enums.*;
import softwareSolutions.maplenou.common.exception.BusinessException;
import softwareSolutions.maplenou.common.exception.ResourceNotFoundException;
import softwareSolutions.maplenou.module.notification.NotificationService;
import softwareSolutions.maplenou.module.order.dto.*;
import softwareSolutions.maplenou.module.order.payment.*;
import softwareSolutions.maplenou.module.order.dto.*;
import softwareSolutions.maplenou.module.order.payment.PaymentGatewayRouter;
import softwareSolutions.maplenou.module.order.payment.PaymentRequest;
import softwareSolutions.maplenou.module.order.payment.PaymentResult;
import softwareSolutions.maplenou.module.product.Product;
import softwareSolutions.maplenou.module.user.User;
import softwareSolutions.maplenou.security.UserPrincipal;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.apache.coyote.BadRequestException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

/**
 * Service de gestion des commandes.
 * <p>
 * Orchestration :
 * 1. Valider le panier (stock, disponibilité)
 * 2. Créer la commande (snapshot des prix)
 * 3. Décrémenter les stocks
 * 4. Vider le panier
 * 5. Initier le paiement via la bonne passerelle
 * 6. Créer la Transaction en base
 * <p>
 * La confirmation du paiement arrive soit par webhook (FedaPay / Stripe)
 * soit par vérification polling — géré dans confirmPayment().
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class OrderService {

    private final OrderRepository orderRepository;
    private final TransactionRepository transactionRepository;
    private final CartService cartService;
    private final PaymentGatewayRouter paymentRouter;
    private final NotificationService notificationService;

    @Value("${app.base-url}")
    private String appBaseUrl;

    /**
     * Transforme le panier en commande et initie le paiement.
     * Opération entièrement transactionnelle : si le paiement échoue à l'initiation,
     * la commande reste en statut PENDING (elle ne sera pas confirmée).
     */
    @Auditable(action = "ORDER_PLACED", entityType = "Order")
    @Transactional
    public PaymentInitResponse placeOrder(PlaceOrderRequest request) {
        UUID userId = getCurrentUserId();

        // 1. Charger et valider le panier
        Cart cart = cartService.getOrCreateCart(userId);
        if (cart.getItems().isEmpty()) {
            throw new BusinessException("Votre panier est vide");
        }

        validateCartStock(cart);

        // 2. Créer la commande avec snapshot des prix
        Order order = Order.builder()
                .buyer(cart.getUser())
                .shippingAddress(request.getShippingAddress())
                .note(request.getNote())
                .status(OrderStatus.PENDING)
                .build();

        List<OrderItem> orderItems = cart.getItems().stream()
                .map(cartItem -> {
                    Product p = cartItem.getProduct();
                    BigDecimal price = p.getEffectivePrice(); // snapshot prix promo ou normal

                    return OrderItem.builder()
                            .order(order)
                            .product(p)
                            .quantity(cartItem.getQuantity())
                            .unitPrice(price)
                            .build();
                })
                .toList();

        order.getItems().addAll(orderItems);

        BigDecimal total = orderItems.stream()
                .map(OrderItem::getSubtotal)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        order.setTotalAmount(total);

        Order savedOrder = orderRepository.save(order);

        // 3. Décrémenter les stocks
        cart.getItems().forEach(item -> {
            Product p = item.getProduct();
            p.setStockQuantity(p.getStockQuantity() - item.getQuantity());
            // La mise à jour est persistée via le dirty-checking JPA
        });

        // 4. Vider le panier
        cartService.clearCart();

        // 5. Initier le paiement
        String currency = request.getPaymentMethod() == PaymentMethod.STRIPE ? "EUR" : "XOF";

        PaymentRequest paymentRequest = PaymentRequest.builder()
                .orderId(savedOrder.getId())
                .amount(total)
                .currency(currency)
                .customerEmail(cart.getUser().getEmail())
                .customerPhone(request.getPhoneNumber())
                .description("Commande Maplenou #" + savedOrder.getId())
                .callbackUrl(appBaseUrl + "/api/payments/callback?orderId=" + savedOrder.getId())
                .build();

        PaymentResult result = paymentRouter
                .resolve(request.getPaymentMethod())
                .initiate(paymentRequest);

        // 6. Enregistrer la transaction
        Transaction tx = Transaction.builder()
                .order(savedOrder)
                .amount(total)
                .method(request.getPaymentMethod())
                .status(result.getStatus())
                .providerReference(result.getProviderReference())
                .providerResponse(result.getRawResponse())
                .build();
        transactionRepository.save(tx);

        log.info("Commande {} créée — paiement {} initié (ref: {})",
                savedOrder.getId(), request.getPaymentMethod(), result.getProviderReference());

        return PaymentInitResponse.builder()
                .orderId(savedOrder.getId())
                .providerReference(result.getProviderReference())
                .redirectUrlOrClientSecret(result.getRedirectUrl())
                .status(result.getStatus())
                .build();
    }

    /**
     * Confirme une commande après vérification du paiement auprès du prestataire.
     * Appelé par le webhook FedaPay ou Stripe, ou en polling depuis le client.
     *
     * @param providerReference ID FedaPay ou Stripe PaymentIntent ID
     * @param method            méthode de paiement pour résoudre la bonne gateway
     */
    @Auditable(action = "PAYMENT_CONFIRMED", entityType = "Order", entityIdParam = "orderId")
    @Transactional
    public Order confirmPayment(String providerReference, PaymentMethod method) {
        Transaction tx = transactionRepository.findByProviderReference(providerReference)
                .orElseThrow(() -> new ResourceNotFoundException(
                        "Transaction introuvable : " + providerReference));

        PaymentResult result = paymentRouter.resolve(method).verify(providerReference);
        tx.setStatus(result.getStatus());
        tx.setProviderResponse(result.getRawResponse());
        transactionRepository.save(tx);

        Order order = tx.getOrder();

        if (result.getStatus() == PaymentStatus.SUCCESS) {
            order.setStatus(OrderStatus.CONFIRMED);
            order.getItems().stream()
                    .map(item -> item.getProduct().getShop().getSeller())
                    .collect(java.util.stream.Collectors.toMap(
                            User::getId,
                            u -> u,
                            (a, b) -> a   // déduplique si même vendeur sur plusieurs items
                    ))
                    .values()
                    .forEach(seller -> notificationService.send(
                            seller.getId(),
                            "🛍️ Nouvelle commande",
                            "Vous avez reçu une nouvelle commande de "
                                    + order.getBuyer().getName()
                                    + " — "
                                    + order.getTotalAmount().toPlainString() + " FCFA",
                            NotificationType.NEW_ORDER_RECEIVED,
                            "ORDER",
                            order.getId()
                    ));
        } else if (result.getStatus() == PaymentStatus.FAILED) {
            order.setStatus(OrderStatus.CANCELLED);
            restoreStock(order);
        }

        return orderRepository.save(order); // retourne Order, pas OrderDto
    }

    @Transactional(readOnly = true)
    public Page<OrderDto> getMyOrders(Pageable pageable) {
        UUID userId = getCurrentUserId();
        return orderRepository
                .findByBuyerIdOrderByCreatedAtDesc(userId, pageable)
                .map(this::toOrderDto);
    }

    @Transactional(readOnly = true)
    public OrderDto getMyOrder(UUID orderId) {
        UUID userId = getCurrentUserId();
        Order order = orderRepository.findByIdWithItems(orderId)
                .orElseThrow(() -> new ResourceNotFoundException("Commande introuvable"));
        if (!order.getBuyer().getId().equals(userId)) {
            throw new BusinessException("Accès refusé");
        }
        return toOrderDto(order);
    }

    @Transactional(readOnly = true)
    public Page<OrderDto> getSellerOrders(Pageable pageable) {
        UUID sellerId = getCurrentUserId();
        return orderRepository
                .findOrdersBySellerId(sellerId, pageable)
                .map(this::toOrderDto);
    }

    // ─── Admin : mise à jour du statut ────────────────────────────────────────

    @Transactional
    public OrderDto updateOrderStatus(UUID orderId, UpdateOrderStatusRequest request) {
        Order order = orderRepository.findById(orderId)
                .orElseThrow(() -> new ResourceNotFoundException("Commande introuvable"));

        validateStatusTransition(order.getStatus(), request.getStatus());
        order.setStatus(request.getStatus());

        log.info("Statut commande {} mis à jour : {} → {}",
                orderId, order.getStatus(), request.getStatus());

        return toOrderDto(orderRepository.save(order));
    }

    private void validateCartStock(Cart cart) {
        cart.getItems().forEach(item -> {
            if (item.getProduct().getStockQuantity() < item.getQuantity()) {
                throw new BusinessException(
                        String.format("Stock insuffisant pour '%s'", item.getProduct().getName())
                );
            }
            if (item.getProduct().getStatus() != ProductStatus.APPROVED) {
                throw new BusinessException(
                        String.format("Le produit '%s' n'est plus disponible",
                                item.getProduct().getName())
                );
            }
        });
    }

    private void restoreStock(Order order) {
        order.getItems().forEach(item -> {
            Product p = item.getProduct();
            p.setStockQuantity(p.getStockQuantity() + item.getQuantity());
        });
    }

    private void validateStatusTransition(OrderStatus current, OrderStatus next) {
        boolean valid = switch (current) {
            case PENDING -> next == OrderStatus.CONFIRMED || next == OrderStatus.CANCELLED;
            case CONFIRMED -> next == OrderStatus.PROCESSING || next == OrderStatus.CANCELLED;
            case PROCESSING -> next == OrderStatus.SHIPPED;
            case SHIPPED -> next == OrderStatus.DELIVERED;
            case DELIVERED -> next == OrderStatus.REFUNDED;
            default -> false;
        };
        if (!valid) {
            throw new BusinessException(
                    String.format("Transition de statut invalide : %s → %s", current, next)
            );
        }
    }

    private UUID getCurrentUserId() {
        return ((UserPrincipal) SecurityContextHolder.getContext()
                .getAuthentication().getPrincipal()).getId();
    }

    private OrderDto toOrderDto(Order order) {
        List<OrderItemDto> items = order.getItems().stream()
                .map(i -> OrderItemDto.builder()
                        .id(i.getId())
                        .productId(i.getProduct().getId())
                        .productName(i.getProduct().getName())
                        .quantity(i.getQuantity())
                        .unitPrice(i.getUnitPrice())
                        .subtotal(i.getSubtotal())
                        .build())
                .toList();

        return OrderDto.builder()
                .id(order.getId())
                .status(order.getStatus())
                .totalAmount(order.getTotalAmount())
                .shippingAddress(order.getShippingAddress())
                .note(order.getNote())
                .items(items)
                .createdAt(order.getCreatedAt())
                .updatedAt(order.getUpdatedAt())
                .build();
    }

    /**
     * Annule une commande via la référence FedaPay
     */
    @Transactional
    public Order cancelOrderByProviderReference(String providerReference) {
        Transaction tx = transactionRepository.findByProviderReference(providerReference)
                .orElseThrow(() -> new ResourceNotFoundException(
                        "Transaction introuvable : " + providerReference));

        Order order = tx.getOrder();
        order.setStatus(OrderStatus.CANCELLED);
        restoreStock(order);

        return orderRepository.save(order); // retourne Order
    }

    public String getProviderReferenceByOrderId(String orderIdStr) throws BadRequestException {
        try {
            // Convertir la String en UUID
            UUID orderId = UUID.fromString(orderIdStr);

            // Chercher en BDD et retourner la valeur ou lever une exception personnalisée
            return orderRepository.findProviderReferenceById(orderId)
                    .orElseThrow(() -> new ResourceNotFoundException("Aucune commande trouvée avec l'ID : " + orderIdStr));

        } catch (IllegalArgumentException e) {
            log.error("Format d'UUID invalide transmis au callback : {}", orderIdStr);
            throw new BadRequestException("Format d'identifiant de commande invalide");
        }
    }

    // Nouvelle méthode pour le vendeur — CONFIRMED → DELIVERED directement
    public OrderDto confirmDelivery(UUID orderId) {
        UUID sellerId = getCurrentUserId();
        Order order = orderRepository.findById(orderId)
                .orElseThrow(() -> new ResourceNotFoundException("Commande introuvable"));

        // Vérifier que la commande appartient bien à ce vendeur
        boolean isSeller = order.getItems().stream()
                .anyMatch(i -> i.getProduct().getShop().getSeller().getId().equals(sellerId));
        if (!isSeller) throw new BusinessException("Accès refusé");

        if (order.getStatus() != OrderStatus.CONFIRMED) {
            throw new BusinessException("Seules les commandes confirmées peuvent être marquées livrées");
        }

        order.setStatus(OrderStatus.DELIVERED);
        log.info("Commande {} marquée livrée par le vendeur {}", orderId, sellerId);
        return toOrderDto(orderRepository.save(order));
    }
}