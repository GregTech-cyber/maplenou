package softwareSolutions.maplenou.module.order;

import softwareSolutions.maplenou.common.enums.NotificationType;
import softwareSolutions.maplenou.common.response.ApiResponse;
import softwareSolutions.maplenou.common.enums.PaymentMethod;
import softwareSolutions.maplenou.module.notification.NotificationService;
import softwareSolutions.maplenou.module.order.dto.*;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.web.PageableDefault;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.Map;
import java.util.UUID;

@SuppressWarnings("unchecked")
@Slf4j
@RestController
@RequiredArgsConstructor
public class OrderController {

    private final CartService cartService;
    private final OrderService orderService;
    private final NotificationService notificationService;

    @GetMapping("/api/cart")
    @PreAuthorize("hasAnyRole('BUYER', 'SELLER')")
    public ResponseEntity<ApiResponse<CartDto>> getCart() {
        return ResponseEntity.ok(
                ApiResponse.success("Panier récupéré", cartService.getMyCart())
        );
    }

    @PostMapping("/api/cart/items")
    @PreAuthorize("hasAnyRole('BUYER', 'SELLER')")
    public ResponseEntity<ApiResponse<CartDto>> addToCart(
            @Valid @RequestBody AddToCartRequest request) {
        return ResponseEntity.ok(
                ApiResponse.success("Produit ajouté au panier", cartService.addItem(request))
        );
    }

    @PutMapping("/api/cart/items/{productId}")
    @PreAuthorize("hasAnyRole('BUYER', 'SELLER')")
    public ResponseEntity<ApiResponse<CartDto>> updateCartItem(
            @PathVariable UUID productId,
            @RequestParam @jakarta.validation.constraints.Min(0) Integer quantity) {
        return ResponseEntity.ok(
                ApiResponse.success("Panier mis à jour",
                        cartService.updateItemQuantity(productId, quantity))
        );
    }

    @DeleteMapping("/api/cart/items/{productId}")
    @PreAuthorize("hasAnyRole('BUYER', 'SELLER')")
    public ResponseEntity<ApiResponse<Void>> removeFromCart(@PathVariable UUID productId) {
        cartService.removeItem(productId);
        return ResponseEntity.ok(ApiResponse.success("Produit retiré du panier", null));
    }

    @DeleteMapping("/api/cart")
    @PreAuthorize("hasAnyRole('BUYER', 'SELLER')")
    public ResponseEntity<ApiResponse<Void>> clearCart() {
        cartService.clearCart();
        return ResponseEntity.ok(ApiResponse.success("Panier vidé", null));
    }

    @PostMapping("/api/orders")
    @PreAuthorize("hasAnyRole('BUYER', 'SELLER')")
    public ResponseEntity<ApiResponse<PaymentInitResponse>> placeOrder(
            @Valid @RequestBody PlaceOrderRequest request) throws Exception {
        return ResponseEntity.ok(
                ApiResponse.success("Commande créée — paiement initié",
                        orderService.placeOrder(request))
        );
    }

    @GetMapping("/api/orders/my")
    @PreAuthorize("hasAnyRole('BUYER', 'SELLER')")
    public ResponseEntity<ApiResponse<Page<OrderDto>>> getMyOrders(
            @PageableDefault() Pageable pageable) {
        return ResponseEntity.ok(
                ApiResponse.success("Commandes récupérées", orderService.getMyOrders(pageable))
        );
    }

    @GetMapping("/api/orders/my/{orderId}")
    @PreAuthorize("hasAnyRole('BUYER', 'SELLER')")
    public ResponseEntity<ApiResponse<OrderDto>> getMyOrder(@PathVariable UUID orderId) {
        return ResponseEntity.ok(
                ApiResponse.success("Commande récupérée", orderService.getMyOrder(orderId))
        );
    }

    @GetMapping("/api/orders/seller")
    @PreAuthorize("hasRole('SELLER')")
    public ResponseEntity<ApiResponse<Page<OrderDto>>> getSellerOrders(
            @PageableDefault() Pageable pageable) {
        return ResponseEntity.ok(
                ApiResponse.success("Commandes récupérées", orderService.getSellerOrders(pageable))
        );
    }

    @PutMapping("/api/orders/{orderId}/status")
    @PreAuthorize("hasAnyRole('ADMIN')")
    public ResponseEntity<ApiResponse<OrderDto>> updateOrderStatus(
            @PathVariable UUID orderId,
            @Valid @RequestBody UpdateOrderStatusRequest request) {
        return ResponseEntity.ok(
                ApiResponse.success("Statut mis à jour",
                        orderService.updateOrderStatus(orderId, request))
        );
    }

    @PostMapping("/api/payments/webhook/fedapay")
    public ResponseEntity<Void> fedapayWebhook(
            @RequestBody Map<String, Object> payload) {
        log.info("📩 Webhook FedaPay reçu : {}", payload);

        try {
            String eventName = (String) payload.get("name");

            Map<String, Object> entity =
                    (Map<String, Object>) payload.get("entity");
            if (entity == null) {
                log.warn("⚠️ Pas d'objet 'entity' trouvé");
                return ResponseEntity.badRequest().build();
            }

            String fedapayId = String.valueOf(entity.get("id"));
            String fedapayStatus = (String) entity.get("status");

            log.info("🔍 Event [{}] — transaction {} : {}",
                    eventName, fedapayId, fedapayStatus);

            switch (fedapayStatus.toLowerCase()) {

                case "approved" -> {
                    Order order = orderService.confirmPayment(fedapayId, PaymentMethod.TMONEY);
                    notificationService.send(
                            order.getBuyer().getId(),
                            "✅ Paiement confirmé",
                            "Votre commande #" + order.getId().toString().substring(0, 8).toUpperCase() + " a été confirmée.",
                            NotificationType.ORDER_CONFIRMED,
                            "ORDER",
                            order.getId()
                    );
                }

                case "declined", "canceled" -> {
                    Order order = orderService.cancelOrderByProviderReference(fedapayId);
                    notificationService.send(
                            order.getBuyer().getId(),
                            "❌ Commande annulée",
                            "Votre commande #" + order.getId().toString().substring(0, 8).toUpperCase() + " a été annulée.",
                            NotificationType.ORDER_CANCELLED,
                            "ORDER",
                            order.getId()
                    );
                }

                default -> log.info("⏳ Statut intermédiaire ignoré : {}", fedapayStatus);
            }

            return ResponseEntity.ok().build();

        } catch (Exception e) {
            log.error("🔥 Erreur webhook FedaPay", e);
            return ResponseEntity.ok().build();
        }
    }

    @PostMapping("/api/payments/webhook/stripe")
    public ResponseEntity<Void> stripeWebhook(
            @RequestBody java.util.Map<String, Object> payload) {
        @SuppressWarnings("unchecked")
        java.util.Map<String, Object> data = (java.util.Map<String, Object>) payload.get("data");
        @SuppressWarnings("unchecked")
        java.util.Map<String, Object> object = (java.util.Map<String, Object>) data.get("object");
        String paymentIntentId = (String) object.get("id");

        orderService.confirmPayment(paymentIntentId, PaymentMethod.STRIPE);
        return ResponseEntity.ok().build();
    }

    @GetMapping("/api/payments/verify")
    @PreAuthorize("hasAnyRole('BUYER', 'SELLER')")
    public ResponseEntity<ApiResponse<Order>> verifyPayment(
            @RequestParam String providerReference,
            @RequestParam PaymentMethod method) {
        return ResponseEntity.ok(
                ApiResponse.success("Vérification effectuée",
                        orderService.confirmPayment(providerReference, method))
        );
    }

    @GetMapping("/api/payments/callback")
    public ResponseEntity<String> paymentCallback(
            @RequestParam("orderId") String orderId) {
        log.info("🔔 Callback reçu pour la commande : {}", orderId);
        return ResponseEntity.ok("Paiement en cours de traitement…");
    }

    @PatchMapping("/api/orders/{orderId}/deliver")
    @PreAuthorize("hasRole('SELLER')")
    public ResponseEntity<ApiResponse<OrderDto>> confirmDelivery(@PathVariable UUID orderId) {
        return ResponseEntity.ok(
                ApiResponse.success("Commande marquée livrée",
                        orderService.confirmDelivery(orderId))
        );
    }
}