package softwareSolutions.maplenou.module.product;

import softwareSolutions.maplenou.common.enums.NotificationType;
import softwareSolutions.maplenou.common.enums.ProductStatus;
import softwareSolutions.maplenou.module.notification.NotificationService;
import softwareSolutions.maplenou.module.user.User;
import softwareSolutions.maplenou.module.user.UserRepository;
import jakarta.transaction.Transactional;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.hibernate.Hibernate;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class ProductModerationService {

    private final ProductRepository productRepository;
    private final NotificationService notificationService;

    // Pour les tests uniquement
    public static final boolean TEST_MODE = true;
    public static final int TEST_DELAY_HOURS = 0;

    // Auto-référence pour l'appel interne (évite les problèmes de proxy)
    private ProductModerationService self;

    // Liste noire de mots interdits
    private static final List<String> BANNED_WORDS = List.of(
            "contrefaçon", "faux", "arme", "drogue", "cannabis",
            "falsifié", "illicite", "piraterie", "explosif"
    );

    // Seuils de confiance
    private static final int TRUST_THRESHOLD_ACTIVE = 5;
    private static final int TRUST_THRESHOLD_SUSPEND = 3;
    
    /**
     * Détermine le statut initial d'un produit selon le trust du vendeur
     */
    public ProductStatus determineInitialStatus(User seller, Product product) {

        // 1️⃣ Vérification des mots interdits
        if (containsBannedWords(product)) {
            log.warn("Produit {} rejeté : mots interdits détectés", product.getName());
            seller.setRejectedProductsCount(seller.getRejectedProductsCount() + 1);
            return ProductStatus.REJECTED;
        }

        // 2️⃣ Vérification des seuils de confiance
        int approvedCount = seller.getApprovedProductsCount();
        int rejectedCount = seller.getRejectedProductsCount();

        // Vendeur peu fiable → PENDING
        if (rejectedCount >= TRUST_THRESHOLD_SUSPEND) {
            log.info("Vendeur {} a {} rejets → produit en PENDING", seller.getEmail(), rejectedCount);
            return ProductStatus.PENDING;
        }

        // Vendeur de confiance → ACTIVE direct
        if (approvedCount >= TRUST_THRESHOLD_ACTIVE) {
            log.info("Vendeur {} a {} produits approuvés → ACTIVE direct", seller.getEmail(), approvedCount);
            return ProductStatus.APPROVED;
        }

        // Nouveau vendeur → PENDING (validation auto après 24h ou notification admin)
        if (isNewSeller(seller)) {
            log.info("Nouveau vendeur {} → produit en PENDING", seller.getEmail());
            return ProductStatus.PENDING;
        }

        // Cas normal → ACTIVE
        return ProductStatus.APPROVED;
    }

    /**
     * Vérifie si le produit contient des mots interdits (publique pour accès externe)
     */
    public boolean containsBannedWords(Product product) {
        if (product == null) return false;

        String name = product.getName() != null ? product.getName().toLowerCase() : "";
        String description = product.getDescription() != null
                ? product.getDescription().toLowerCase() : "";

        return BANNED_WORDS.stream()
                .anyMatch(word -> name.contains(word) || description.contains(word));
    }

    /**
     * Vérifie si le vendeur est nouveau (moins de 7 jours)
     */
    private boolean isNewSeller(User seller) {
        return seller.getCreatedAt() != null &&
                seller.getCreatedAt().isAfter(LocalDateTime.now().minusDays(7));
    }

    /**
     * Met à jour les statistiques du vendeur après action admin
     */
    public void updateSellerStats(User seller, ProductStatus oldStatus, ProductStatus newStatus) {
        if (oldStatus == ProductStatus.PENDING && newStatus == ProductStatus.APPROVED) {
            seller.setApprovedProductsCount(seller.getApprovedProductsCount() + 1);
        } else if (oldStatus == ProductStatus.PENDING && newStatus == ProductStatus.REJECTED) {
            seller.setRejectedProductsCount(seller.getRejectedProductsCount() + 1);
        } else if (newStatus == ProductStatus.SUSPENDED) {
            seller.setSuspendedProductsCount(seller.getSuspendedProductsCount() + 1);
        }

        // Recalculer le trust score (0-100)
        int trustScore = 100 - (seller.getRejectedProductsCount() * 20);
        trustScore = Math.max(0, Math.min(100, trustScore));
        seller.setTrustScore(trustScore);
    }

    @Async
    public void scheduleAutoApproval(UUID productId, int hours) {
        long delayMillis = TEST_MODE ? 5000L : hours * 3600000L;

        try {
            Thread.sleep(delayMillis);
            autoApproveProduct(productId);  // Cette méthode doit être @Transactional
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            log.error("Auto-approval interrompu pour produit {}", productId);
        }
    }

    // Dans ProductModerationService.java

    @Transactional  // ← AJOUTER cette annotation
    public void autoApproveProduct(UUID productId) {
        Product product = productRepository.findById(productId).orElse(null);
        if (product != null && product.getStatus() == ProductStatus.PENDING) {
            // Force l'initialisation des proxies avant la fermeture de la session
            Hibernate.initialize(product.getShop());
            Hibernate.initialize(product.getShop().getSeller());

            if (!containsBannedWords(product)) {
                product.setStatus(ProductStatus.APPROVED);
                productRepository.save(product);

                User seller = product.getShop().getSeller();
                notificationService.send(
                        seller.getId(),
                        "Produit automatiquement approuvé",
                        "Votre produit \"" + product.getName() + "\" est maintenant en ligne",
                        NotificationType.PRODUCT_APPROVED,
                        "PRODUCT",
                        product.getId()
                );

                log.info("Produit {} auto-approuvé après 24h", productId);
            } else {
                product.setStatus(ProductStatus.REJECTED);
                productRepository.save(product);
                // ... notification de rejet
            }
        }
    }

    /**
     * Validation automatique des produits PENDING après 24h
     */
    @Async
    @Scheduled(fixedDelay = 3600000) // vérifier toutes les heures
    public void autoApprovePendingProducts() {
        LocalDateTime cutoff = LocalDateTime.now().minusHours(24);
        List<Product> pendingProducts = productRepository.findByStatusAndCreatedAtBefore(
                ProductStatus.PENDING, cutoff
        );

        for (Product product : pendingProducts) {
            User seller = product.getShop().getSeller();

            // Vérifier à nouveau les mots interdits
            if (!containsBannedWords(product)) {
                product.setStatus(ProductStatus.APPROVED);
                productRepository.save(product);

                // Notifier le vendeur
                notificationService.send(
                        seller.getId(),
                        "Produit automatiquement approuvé",
                        "Votre produit \"" + product.getName() + "\" est maintenant en ligne",
                        NotificationType.PRODUCT_APPROVED,
                        "PRODUCT",
                        product.getId()
                );

                log.info("Produit {} auto-approuvé après 24h", product.getId());
            } else {
                // Si mots interdits détectés, rejeter définitivement
                product.setStatus(ProductStatus.REJECTED);
                productRepository.save(product);

                notificationService.send(
                        seller.getId(),
                        "Produit rejeté automatiquement",
                        "Votre produit \"" + product.getName() + "\" contient des termes interdits",
                        NotificationType.PRODUCT_REJECTED,
                        "PRODUCT",
                        product.getId()
                );

                log.warn("Produit {} rejeté auto : mots interdits", product.getId());
            }
        }
    }
}