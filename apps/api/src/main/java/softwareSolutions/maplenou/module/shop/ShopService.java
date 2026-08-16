package softwareSolutions.maplenou.module.shop;

import softwareSolutions.maplenou.aspect.Auditable;
import softwareSolutions.maplenou.common.enums.NotificationType;
import softwareSolutions.maplenou.common.enums.ShopStatus;
import softwareSolutions.maplenou.common.enums.UserRole;
import softwareSolutions.maplenou.common.exception.BusinessException;
import softwareSolutions.maplenou.common.exception.ResourceNotFoundException;
import softwareSolutions.maplenou.config.CloudinaryService;
import softwareSolutions.maplenou.module.notification.NotificationService;
import softwareSolutions.maplenou.module.shop.dto.*;
import softwareSolutions.maplenou.module.shop.dto.*;
import softwareSolutions.maplenou.module.user.User;
import softwareSolutions.maplenou.module.user.UserRepository;
import softwareSolutions.maplenou.security.UserPrincipal;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.util.Map;
import java.util.UUID;

/**
 * Service de gestion des boutiques.
 * <p>
 * Règles métier :
 * - Un SELLER ne peut avoir qu'une seule boutique
 * - Une boutique nouvellement créée est en statut PENDING
 * (un admin doit l'approuver avant qu'elle soit visible)
 * - Seul l'admin peut changer le statut (APPROVED / SUSPENDED / PENDING)
 * - Le vendeur ne peut modifier que sa propre boutique
 * - Les images (logo / bannière) passent par Cloudinary
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ShopService {

    private final ShopRepository shopRepository;
    private final UserRepository userRepository;
    private final CloudinaryService cloudinaryService;
    private final NotificationService notificationService;

    /**
     * Crée une boutique pour le vendeur connecté.
     * Lève une exception si le vendeur possède déjà une boutique.
     */
    @Auditable(action = "SHOP_CREATED", entityType = "Shop")
    @Transactional
    public ShopDto createShop(CreateShopRequest request) {
        UUID sellerId = getCurrentUserId();

        // Un vendeur = une boutique maximum
        if (shopRepository.findBySellerId(sellerId).isPresent()) {
            throw new BusinessException("Vous possédez déjà une boutique");
        }

        User seller = userRepository.findById(sellerId)
                .orElseThrow(() -> new ResourceNotFoundException("Utilisateur introuvable"));

        // Seuls les SELLERs peuvent créer une boutique
        if (seller.getRole() != UserRole.SELLER) {
            throw new BusinessException("Seul un vendeur peut créer une boutique");
        }

        Shop shop = Shop.builder()
                .seller(seller)
                .name(request.getName())
                .description(request.getDescription())
                .status(ShopStatus.PENDING)
                .build();

        Shop saved = shopRepository.save(shop);
        log.info("Boutique '{}' créée par le vendeur {} — en attente d'approbation",
                saved.getName(), sellerId);

        return toShopDto(saved);
    }

    /**
     * Récupère la boutique du vendeur connecté
     */
    @Transactional(readOnly = true)
    public ShopDto getMyShop() {
        UUID sellerId = getCurrentUserId();
        Shop shop = shopRepository.findBySellerId(sellerId)
                .orElseThrow(() -> new ResourceNotFoundException(
                        "Vous n'avez pas encore de boutique"));
        return toShopDto(shop);
    }

    /**
     * Récupère une boutique par son ID (publique — visible par tous)
     */
    @Transactional(readOnly = true)
    public ShopDto getShopById(UUID shopId) {
        Shop shop = shopRepository.findById(shopId)
                .orElseThrow(() -> new ResourceNotFoundException("Boutique introuvable"));

        // Les boutiques non approuvées ne sont visibles que par leur propriétaire ou un admin
        UserPrincipal principal = getCurrentPrincipal();
        boolean isOwner = shop.getSeller().getId().equals(principal.getId());
        boolean isAdmin = principal.getAuthorities().stream()
                .anyMatch(a -> a.getAuthority().equals("ROLE_ADMIN"));

        if (shop.getStatus() != ShopStatus.APPROVED && !isOwner && !isAdmin) {
            throw new ResourceNotFoundException("Boutique introuvable");
        }

        return toShopDto(shop);
    }

    /**
     * Liste toutes les boutiques approuvées (publique, paginée)
     */
    @Transactional(readOnly = true)
    public Page<ShopSummaryDto> getApprovedShops(Pageable pageable) {
        return shopRepository.findByStatus(ShopStatus.APPROVED, pageable)
                .map(this::toShopSummaryDto);
    }

    /**
     * Liste toutes les boutiques — admin uniquement
     */
    @Transactional(readOnly = true)
    public Page<ShopSummaryDto> getAllShops(Pageable pageable) {
        return shopRepository.findAll(pageable)
                .map(this::toShopSummaryDto);
    }

    /**
     * Met à jour les infos textuelles de la boutique
     */
    @Transactional
    public ShopDto updateShop(UpdateShopRequest request) {
        Shop shop = getOwnedShop();

        if (request.getName() != null && !request.getName().isBlank()) {
            shop.setName(request.getName());
        }
        if (request.getDescription() != null) {
            shop.setDescription(request.getDescription());
        }

        return toShopDto(shopRepository.save(shop));
    }

    /**
     * Upload du logo
     */
    @Transactional
    public ShopDto uploadLogo(MultipartFile file) {
        Shop shop = getOwnedShop();

        // Supprimer l'ancien logo s'il existe
        deleteImageIfPresent(shop.getLogoUrl());

        Map<String, String> result = cloudinaryService.upload(file, "shops/logos");
        shop.setLogoUrl(result.get("url"));

        log.info("Logo mis à jour pour la boutique {}", shop.getId());
        return toShopDto(shopRepository.save(shop));
    }

    /**
     * Upload de la bannière
     */
    @Transactional
    public ShopDto uploadBanner(MultipartFile file) {
        Shop shop = getOwnedShop();

        deleteImageIfPresent(shop.getBannerUrl());

        Map<String, String> result = cloudinaryService.upload(file, "shops/banners");
        shop.setBannerUrl(result.get("url"));

        log.info("Bannière mise à jour pour la boutique {}", shop.getId());
        return toShopDto(shopRepository.save(shop));
    }

    /**
     * Change le statut d'une boutique.
     * Transitions autorisées :
     * PENDING   → APPROVED  (approbation)
     * PENDING   → SUSPENDED (rejet direct)
     * APPROVED  → SUSPENDED (suspension)
     * SUSPENDED → APPROVED  (réactivation)
     */
    @Auditable(action = "SHOP_STATUS_CHANGED", entityType = "Shop", entityIdParam = "shopId")
    @Transactional
    public ShopDto updateShopStatus(UUID shopId, UpdateShopStatusRequest request) {
        Shop shop = shopRepository.findById(shopId)
                .orElseThrow(() -> new ResourceNotFoundException("Boutique introuvable"));

        validateStatusTransition(shop.getStatus(), request.getStatus());

        ShopStatus previous = shop.getStatus();
        ShopStatus newStatus = request.getStatus();
        shop.setStatus(newStatus);
        Shop saved = shopRepository.save(shop);

        log.info("Statut boutique {} : {} → {}", shopId, previous, newStatus);

        // ✅ ENVOI DE LA NOTIFICATION AU VENDEUR
        NotificationType notificationType = switch (newStatus) {
            case APPROVED -> NotificationType.SHOP_APPROVED;
            case SUSPENDED -> NotificationType.SHOP_SUSPENDED;
            case REJECTED -> NotificationType.SHOP_REJECTED;
            case PENDING -> NotificationType.SYSTEM;
        };

        String statusLabel = switch (newStatus) {
            case PENDING -> "en attente de validation";
            case APPROVED -> "active";
            case SUSPENDED -> "suspendue";
            case REJECTED -> "rejetée";
        };

        notificationService.send(
                shop.getSeller().getId(),
                "Statut de votre boutique mis à jour",
                "Votre boutique \"" + shop.getName() + "\" est maintenant " + statusLabel,
                notificationType,
                "SHOP",
                shop.getId()
        );

        return toShopDto(saved);
    }

    /**
     * Récupère la boutique du vendeur connecté — lève une exception si elle n'existe pas
     */
    private Shop getOwnedShop() {
        UUID sellerId = getCurrentUserId();
        return shopRepository.findBySellerId(sellerId)
                .orElseThrow(() -> new ResourceNotFoundException("Boutique introuvable"));
    }

    private void validateStatusTransition(ShopStatus current, ShopStatus next) {
        boolean valid = switch (current) {
            case PENDING -> next == ShopStatus.APPROVED || next == ShopStatus.SUSPENDED;
            case APPROVED -> next == ShopStatus.SUSPENDED;
            case SUSPENDED -> next == ShopStatus.APPROVED;
            case REJECTED -> next == ShopStatus.APPROVED;
        };
        if (!valid) {
            throw new BusinessException(
                    String.format("Transition de statut invalide : %s → %s", current, next)
            );
        }
    }

    /**
     * Extrait le public_id Cloudinary depuis une URL et supprime l'image
     */
    private void deleteImageIfPresent(String imageUrl) {
        if (imageUrl == null || imageUrl.isBlank()) return;
        // L'URL Cloudinary contient le public_id après /upload/
        // ex: https://res.cloudinary.com/demo/image/upload/v123/makplenou/shops/logos/uuid
        try {
            String[] parts = imageUrl.split("/upload/");
            if (parts.length == 2) {
                // Supprimer le préfixe de version (vXXXX/) si présent
                String publicId = parts[1].replaceFirst("^v\\d+/", "");
                // Retirer l'extension
                publicId = publicId.replaceAll("\\.[^.]+$", "");
                cloudinaryService.delete(publicId);
            }
        } catch (Exception e) {
            log.warn("Impossible d'extraire le public_id de l'URL : {}", imageUrl);
        }
    }

    private UUID getCurrentUserId() {
        return getCurrentPrincipal().getId();
    }

    private UserPrincipal getCurrentPrincipal() {
        return (UserPrincipal) SecurityContextHolder.getContext()
                .getAuthentication().getPrincipal();
    }

    private ShopDto toShopDto(Shop shop) {
        return ShopDto.builder()
                .id(shop.getId())
                .sellerId(shop.getSeller().getId())
                .sellerName(shop.getSeller().getName())
                .name(shop.getName())
                .description(shop.getDescription())
                .logoUrl(shop.getLogoUrl())
                .bannerUrl(shop.getBannerUrl())
                .status(shop.getStatus())
                .createdAt(shop.getCreatedAt())
                .updatedAt(shop.getUpdatedAt())
                .build();
    }

    private ShopSummaryDto toShopSummaryDto(Shop shop) {
        return ShopSummaryDto.builder()
                .id(shop.getId())
                .name(shop.getName())
                .logoUrl(shop.getLogoUrl())
                .status(shop.getStatus())
                .build();
    }
}