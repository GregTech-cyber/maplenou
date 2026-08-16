package softwareSolutions.maplenou.module.product;

import softwareSolutions.maplenou.aspect.Auditable;
import softwareSolutions.maplenou.common.enums.NotificationType;
import softwareSolutions.maplenou.common.enums.ProductStatus;
import softwareSolutions.maplenou.common.exception.BusinessException;
import softwareSolutions.maplenou.common.exception.ResourceNotFoundException;
import softwareSolutions.maplenou.config.CloudinaryService;
import softwareSolutions.maplenou.module.admin.dto.AdminProductDto;
import softwareSolutions.maplenou.module.category.Category;
import softwareSolutions.maplenou.module.category.CategoryRepository;
import softwareSolutions.maplenou.module.notification.NotificationService;
import softwareSolutions.maplenou.module.product.dto.*;
import softwareSolutions.maplenou.module.product.dto.CreateProductRequest;
import softwareSolutions.maplenou.module.product.dto.ProductDto;
import softwareSolutions.maplenou.module.product.dto.ProductImageDto;
import softwareSolutions.maplenou.module.product.dto.UpdateProductRequest;
import softwareSolutions.maplenou.module.shop.Shop;
import softwareSolutions.maplenou.module.shop.ShopRepository;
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
 * Service métier du module produit.
 * Responsabilités :
 * - Catalogue public paginé (lecture)
 * - CRUD complet pour les vendeurs
 * - Upload / suppression d'images via Cloudinary
 * - Contrôle de propriété (un vendeur ne modifie que ses propres produits)
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ProductService {

    private final ProductRepository productRepository;
    private final ShopRepository shopRepository;
    private final CategoryRepository categoryRepository;
    private final ProductImageRepository productImageRepository;
    private final CloudinaryService cloudinaryService;
    private final ProductModerationService moderationService;
    private final NotificationService notificationService;
    private final UserRepository userRepository;

    /**
     * Catalogue public paginé avec recherche textuelle optionnelle.
     * Retourne uniquement les produits ACTIVE.
     */
    @Transactional(readOnly = true)
    public Page<ProductDto> getPublicCatalogue(String keyword, Pageable pageable) {
        return productRepository
                .findAllActive(keyword, pageable)
                .map(this::toDto);
    }

    /**
     * Catalogue public filtré par catégorie.
     */
    @Transactional(readOnly = true)
    public Page<ProductDto> getByCategory(UUID categoryId, Pageable pageable) {
        return productRepository
                .findActiveByCategory(categoryId, pageable)
                .map(this::toDto);
    }

    /**
     * Fiche produit publique.
     */
    @Transactional(readOnly = true)
    public ProductDto getPublicProduct(UUID productId) {
        Product product = findActiveProductById(productId);
        return toDto(product);
    }

    /**
     * Produits actifs d'une boutique (vue publique).
     */
    @Transactional(readOnly = true)
    public Page<ProductDto> getPublicProductsByShop(UUID shopId, Pageable pageable) {
        return productRepository
                .findByShopIdAndStatus(shopId, ProductStatus.APPROVED, pageable)
                .map(this::toDto);
    }

    /**
     * Tous les produits du vendeur connecté (tous statuts).
     */
    @Transactional(readOnly = true)
    public Page<ProductDto> getMyProducts(Pageable pageable) {
        UUID sellerId = getCurrentUserId();
        Shop shop = shopRepository.findBySellerId(sellerId)
                .orElseThrow(() -> new BusinessException(
                        "Vous n'avez pas encore de boutique"
                ));
        return productRepository
                .findByShopId(shop.getId(), pageable)
                .map(this::toDto);
    }

    /**
     * Crée un nouveau produit dans la boutique du vendeur connecté.
     */
    @Auditable(action = "PRODUCT_CREATED", entityType = "Product")
    @Transactional
    public ProductDto createProduct(CreateProductRequest request) {
        User seller = getCurrentUser();  // ← corrigé (getCurrentUser)
        Shop shop = shopRepository.findById(request.getShopId())
                .orElseThrow(() -> new ResourceNotFoundException("Shop", request.getShopId()));

        // Vérifier que la boutique appartient au vendeur
        if (!shop.getSeller().getId().equals(seller.getId())) {
            throw new BusinessException("Cette boutique ne vous appartient pas");
        }

        Category category = categoryRepository.findById(request.getCategoryId())
                .orElseThrow(() -> new ResourceNotFoundException("Category", request.getCategoryId()));

        Product product = Product.builder()
                .name(request.getName())
                .description(request.getDescription())
                .price(request.getPrice())
                .discountPrice(request.getDiscountPrice())
                .stockQuantity(request.getStockQuantity())
                .shop(shop)
                .category(category)
                .build();

        //Déterminer le statut automatiquement
        ProductStatus initialStatus = moderationService.determineInitialStatus(seller, product);
        product.setStatus(initialStatus);

        Product saved = productRepository.save(product);
        log.info("Produit '{}' créé par {} avec statut {}",
                saved.getName(), seller.getEmail(), initialStatus);

        //Si PENDING, planifier une validation automatique après 24h
        if (initialStatus == ProductStatus.PENDING) {
            moderationService.scheduleAutoApproval(saved.getId(), 24);
        }

        return toDto(saved);
    }

    /**
     * Met à jour un produit existant.
     * Seul le propriétaire du produit peut le modifier.
     */
    @Auditable(action = "PRODUCT_UPDATED", entityType = "Product", entityIdParam = "productId")
    @Transactional
    public ProductDto updateProduct(UUID productId, UpdateProductRequest request) {
        UUID sellerId = getCurrentUserId();
        Product product = findProductOwnedBySeller(productId, sellerId);

        if (request.getName() != null) product.setName(request.getName());
        if (request.getDescription() != null) product.setDescription(request.getDescription());
        if (request.getPrice() != null) product.setPrice(request.getPrice());
        if (request.getDiscountPrice() != null) product.setDiscountPrice(request.getDiscountPrice());
        if (request.getStockQuantity() != null) product.setStockQuantity(request.getStockQuantity());
        if (request.getStatus() != null) product.setStatus(request.getStatus());
        if (request.getCategoryId() != null) product.setCategory(findCategoryById(request.getCategoryId()));

        // Revalider le prix promo si les deux sont présents
        if (product.getDiscountPrice() != null &&
                product.getDiscountPrice().compareTo(product.getPrice()) >= 0) {
            throw new BusinessException(
                    "Le prix promotionnel doit être inférieur au prix normal"
            );
        }

        log.info("Produit mis à jour : {}", product.getId());
        return toDto(productRepository.save(product));
    }

    /**
     * Supprime un produit et toutes ses images (Cloudinary + base de données).
     */
    @Auditable(action = "PRODUCT_DELETED", entityType = "Product", entityIdParam = "productId")
    @Transactional
    public void deleteProduct(UUID productId) {
        UUID sellerId = getCurrentUserId();
        Product product = findProductOwnedBySeller(productId, sellerId);

        // Supprimer les images Cloudinary avant la suppression en base
        product.getImages().forEach(image ->
                cloudinaryService.delete(image.getCloudinaryPublicId())
        );

        productRepository.delete(product);
        log.info("Produit supprimé : {}", productId);
    }

    /**
     * Uploade une image sur Cloudinary et l'associe au produit.
     * La première image uploadée devient automatiquement l'image principale.
     *
     * @param productId  identifiant du produit
     * @param file       fichier image (JPEG, PNG, WebP — max 5 Mo)
     * @param setPrimary true pour forcer cette image comme principale
     */
    @Transactional
    public ProductImageDto addImage(UUID productId, MultipartFile file, boolean setPrimary) {
        UUID sellerId = getCurrentUserId();
        Product product = findProductOwnedBySeller(productId, sellerId);

        // Upload sur Cloudinary
        Map<String, String> uploadResult = cloudinaryService.upload(file, "products");

        // Si c'est la première image ou si setPrimary = true, elle devient principale
        boolean isFirstImage = product.getImages().isEmpty();
        if (setPrimary || isFirstImage) {
            // Retirer le flag primary des autres images
            product.getImages().forEach(img -> img.setPrimary(false));
        }

        ProductImage image = ProductImage.builder()
                .product(product)
                .url(uploadResult.get("url"))
                .cloudinaryPublicId(uploadResult.get("public_id"))
                .primary(setPrimary || isFirstImage)
                .build();

        product.getImages().add(image);
        productRepository.save(product);

        log.info("Image ajoutée au produit {} : {}", productId, uploadResult.get("url"));
        return toImageDto(image);
    }

    /**
     * Supprime une image d'un produit (Cloudinary + base).
     */
    @Transactional
    public void deleteImage(UUID productId, UUID imageId) {
        UUID sellerId = getCurrentUserId();
        findProductOwnedBySeller(productId, sellerId);

        ProductImage image = productImageRepository.findById(imageId)
                .orElseThrow(() -> new ResourceNotFoundException("Image introuvable"));

        cloudinaryService.delete(image.getCloudinaryPublicId());
        productImageRepository.delete(image);

        log.info("Image {} supprimée du produit {}", imageId, productId);
    }

    private Product findActiveProductById(UUID id) {
        return productRepository.findById(id)
                .filter(p -> p.getStatus() == ProductStatus.APPROVED)
                .orElseThrow(() -> new ResourceNotFoundException("Produit introuvable"));
    }

    private Product findProductOwnedBySeller(UUID productId, UUID sellerId) {
        Product product = productRepository.findById(productId)
                .orElseThrow(() -> new ResourceNotFoundException("Produit introuvable"));

        if (!productRepository.existsByIdAndSellerId(productId, sellerId)) {
            throw new BusinessException("Vous n'êtes pas propriétaire de ce produit");
        }

        return product;
    }

    private Category findCategoryById(UUID categoryId) {
        return categoryRepository.findById(categoryId)
                .orElseThrow(() -> new ResourceNotFoundException("Catégorie introuvable"));
    }

    private UUID getCurrentUserId() {
        UserPrincipal principal = (UserPrincipal) SecurityContextHolder
                .getContext()
                .getAuthentication()
                .getPrincipal();
        return principal.getId();
    }

    private ProductDto toDto(Product product) {
        ProductImage primaryImage = product.getPrimaryImage();

        return ProductDto.builder()
                .id(product.getId())
                .name(product.getName())
                .description(product.getDescription())
                .price(product.getPrice())
                .discountPrice(product.getDiscountPrice())
                .effectivePrice(product.getEffectivePrice())
                .stockQuantity(product.getStockQuantity())
                .status(product.getStatus())
                .shopId(product.getShop().getId())
                .shopName(product.getShop().getName())
                .categoryId(product.getCategory().getId())
                .categoryName(product.getCategory().getName())
                .primaryImageUrl(primaryImage != null ? primaryImage.getUrl() : null)
                .images(product.getImages().stream().map(this::toImageDto).toList())
                .createdAt(product.getCreatedAt())
                .updatedAt(product.getUpdatedAt())
                .build();
    }

    private ProductImageDto toImageDto(ProductImage image) {
        return ProductImageDto.builder()
                .id(image.getId())
                .url(image.getUrl())
                .primary(image.isPrimary())
                .build();
    }

    private User getCurrentUser() {
        UserPrincipal principal = (UserPrincipal) SecurityContextHolder
                .getContext()
                .getAuthentication()
                .getPrincipal();

        return userRepository.findById(principal.getId())
                .orElseThrow(() -> new BusinessException("Utilisateur non trouvé"));
    }

    /**
     * Liste tous les produits pour l'admin (tous statuts, recherche, filtrage)
     */
    @Transactional(readOnly = true)
    public Page<AdminProductDto> getAllProductsForAdmin(ProductStatus status, String keyword, Pageable pageable) {
        return productRepository
                .findAllForAdmin(status, keyword, pageable)
                .map(AdminProductDto::from);
    }

    /**
     * Change le statut d'un produit (admin)
     */
    @Auditable(action = "PRODUCT_STATUS_CHANGED", entityType = "Product", entityIdParam = "productId")
    @Transactional
    public AdminProductDto updateProductStatus(UUID productId, ProductStatus newStatus) {
        Product product = productRepository.findById(productId)
                .orElseThrow(() -> new ResourceNotFoundException("Product", productId));

        ProductStatus oldStatus = product.getStatus();
        product.setStatus(newStatus);
        Product saved = productRepository.save(product);

        log.info("Statut produit {} : {} → {}", productId, oldStatus, newStatus);

        // Mettre à jour les statistiques du vendeur
        User seller = product.getShop().getSeller();

        if (oldStatus == ProductStatus.PENDING && newStatus == ProductStatus.APPROVED) {
            seller.setApprovedProductsCount(seller.getApprovedProductsCount() + 1);
        } else if (oldStatus == ProductStatus.PENDING && newStatus == ProductStatus.REJECTED) {
            seller.setRejectedProductsCount(seller.getRejectedProductsCount() + 1);
        } else if (newStatus == ProductStatus.SUSPENDED) {
            seller.setSuspendedProductsCount(seller.getSuspendedProductsCount() + 1);
        }

        // Notifier le vendeur
        String statusLabel = switch (newStatus) {
            case APPROVED -> "approuvé";
            case REJECTED -> "rejeté";
            case SUSPENDED -> "suspendu";
            case PENDING -> "en attente de réexamen";
            case DRAFT, OUT_OF_STOCK -> "mis à jour";
        };

        notificationService.send(
                seller.getId(),
                "Statut de votre produit mis à jour",
                "Votre produit \"" + product.getName() + "\" est maintenant " + statusLabel,
                NotificationType.PRODUCT_STATUS_CHANGED,
                "PRODUCT",
                product.getId()
        );

        return AdminProductDto.from(saved);
    }
}