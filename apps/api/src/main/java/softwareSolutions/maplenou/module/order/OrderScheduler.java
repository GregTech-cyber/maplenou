package softwareSolutions.maplenou.module.order;

import softwareSolutions.maplenou.common.enums.NotificationType;
import softwareSolutions.maplenou.common.enums.OrderStatus;
import softwareSolutions.maplenou.module.notification.NotificationService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Slf4j
@Component
@RequiredArgsConstructor
public class OrderScheduler {

    private final OrderRepository     orderRepository;
    private final NotificationService notificationService;

    /**
     * Annule automatiquement les commandes PENDING depuis plus de 2h.
     * Tourne toutes les 30 minutes.
     * Cas couvert : paiement non complété, page FedaPay abandonnée,
     * webhook jamais reçu sur une transaction réellement échouée.
     */
    @Scheduled(fixedDelay = 1_800_000) // toutes les 30 min
    @Transactional
    public void cancelExpiredPendingOrders() {
        LocalDateTime threshold = LocalDateTime.now().minusHours(2);

        List<Order> expired = orderRepository.findByStatusAndCreatedAtBefore(
                OrderStatus.PENDING, threshold
        );

        if (expired.isEmpty()) return;

        log.info("Scheduler — {} commande(s) PENDING expirée(s) à annuler", expired.size());

        expired.forEach(order -> {
            // Remettre le stock
            order.getItems().forEach(item -> {
                item.getProduct().setStockQuantity(
                        item.getProduct().getStockQuantity() + item.getQuantity()
                );
            });

            order.setStatus(OrderStatus.CANCELLED);

            // Notifier l'acheteur
            notificationService.send(
                    order.getBuyer().getId(),
                    "❌ Commande expirée",
                    "Votre commande #"
                            + order.getId().toString().substring(0, 8).toUpperCase()
                            + " a été annulée faute de paiement confirmé.",
                    NotificationType.ORDER_CANCELLED,
                    "ORDER",
                    order.getId()
            );

            log.info("Commande {} annulée automatiquement (créée le {})",
                    order.getId(), order.getCreatedAt());
        });

        orderRepository.saveAll(expired);
        log.info("Scheduler — annulation terminée pour {} commande(s)", expired.size());
    }

    /**
     * Log de surveillance — commandes CONFIRMED depuis plus de 7 jours
     * sans livraison confirmée. Pas d'annulation automatique ici —
     * le vendeur est peut-être en train de livrer.
     * À terme : notifier le vendeur pour relance.
     */
    @Scheduled(cron = "0 0 9 * * *") // tous les jours à 9h
    @Transactional(readOnly = true)
    public void alertStaleConfirmedOrders() {
        LocalDateTime threshold = LocalDateTime.now().minusDays(7);

        List<Order> stale = orderRepository.findByStatusAndCreatedAtBefore(
                OrderStatus.CONFIRMED, threshold
        );

        if (stale.isEmpty()) return;

        log.warn("{} commande(s) CONFIRMED depuis plus de 7 jours sans livraison :",
                stale.size());
        stale.forEach(o ->
                log.warn("  → Commande {} — acheteur {} — créée le {}",
                        o.getId().toString().substring(0, 8).toUpperCase(),
                        o.getBuyer().getName(),
                        o.getCreatedAt())
        );
    }
}