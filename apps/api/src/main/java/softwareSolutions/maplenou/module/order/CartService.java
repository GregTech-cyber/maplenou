package softwareSolutions.maplenou.module.order;

import softwareSolutions.maplenou.common.enums.ProductStatus;
import softwareSolutions.maplenou.common.exception.BusinessException;
import softwareSolutions.maplenou.common.exception.ResourceNotFoundException;
import softwareSolutions.maplenou.module.order.dto.*;
import softwareSolutions.maplenou.module.order.dto.AddToCartRequest;
import softwareSolutions.maplenou.module.order.dto.CartDto;
import softwareSolutions.maplenou.module.order.dto.CartItemDto;
import softwareSolutions.maplenou.module.product.Product;
import softwareSolutions.maplenou.module.product.ProductRepository;
import softwareSolutions.maplenou.security.UserPrincipal;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import softwareSolutions.maplenou.module.user.User;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class CartService {

    private final CartRepository cartRepository;
    private final CartItemRepository cartItemRepository;
    private final ProductRepository productRepository;

    @Transactional(readOnly = true)
    public CartDto getMyCart() {
        UUID userId = getCurrentUserId();
        Cart cart = getOrCreateCart(userId);
        return toCartDto(cart);
    }

    @Transactional
    public CartDto addItem(AddToCartRequest request) {
        UUID userId = getCurrentUserId();
        Cart cart = getOrCreateCart(userId);
        Product product = findActiveProduct(request.getProductId());

        // Un vendeur ne peut pas acheter ses propres produits
        if (product.getShop() != null &&
                product.getShop().getSeller() != null &&
                product.getShop().getSeller().getId().equals(userId)) {
            throw new BusinessException("Vous ne pouvez pas ajouter vos propres produits au panier.");
        }

        validateStock(product, request.getQuantity());

        cartItemRepository.findByCartIdAndProductId(cart.getId(), product.getId())
                .ifPresentOrElse(
                        item -> {
                            int newQty = item.getQuantity() + request.getQuantity();
                            validateStock(product, newQty);
                            item.setQuantity(newQty);
                            cartItemRepository.save(item);
                        },
                        () -> {
                            CartItem item = CartItem.builder()
                                    .cart(cart)
                                    .product(product)
                                    .quantity(request.getQuantity())
                                    .build();
                            cart.getItems().add(item);
                        }
                );

        Cart saved = cartRepository.save(cart);
        log.debug("Panier mis à jour pour user {} : produit {}", userId, product.getId());
        return toCartDto(saved);
    }

    @Transactional
    public CartDto updateItemQuantity(UUID productId, Integer quantity) {
        UUID userId = getCurrentUserId();
        Cart cart = getOrCreateCart(userId);

        CartItem item = cartItemRepository
                .findByCartIdAndProductId(cart.getId(), productId)
                .orElseThrow(() -> new ResourceNotFoundException("Produit non trouvé dans le panier"));

        if (quantity <= 0) {
            cart.getItems().remove(item);
            cartItemRepository.delete(item);
        } else {
            validateStock(item.getProduct(), quantity);
            item.setQuantity(quantity);
        }

        return toCartDto(cartRepository.save(cart));
    }

    @Transactional
    public CartDto removeItem(UUID productId) {
        UUID userId = getCurrentUserId();
        Cart cart = getOrCreateCart(userId);

        cartItemRepository
                .findByCartIdAndProductId(cart.getId(), productId)
                .ifPresent(item -> {
                    cart.getItems().remove(item);
                    cartItemRepository.delete(item);
                });

        return toCartDto(cartRepository.save(cart));
    }

    @Transactional
    public void clearCart() {
        UUID userId = getCurrentUserId();
        cartRepository.findByUserIdWithItems(userId).ifPresent(cart -> {
            cart.getItems().clear();
            cartRepository.save(cart);
        });
    }

    Cart getOrCreateCart(UUID userId) {
        return cartRepository.findByUserIdWithItems(userId)
                .orElseGet(() -> {
                    Cart newCart = Cart.builder()
                            .user(userReference(userId))
                            .build();
                    return cartRepository.save(newCart);
                });
    }

    private void validateStock(Product product, int requestedQty) {
        if (product.getStockQuantity() < requestedQty) {
            throw new BusinessException(
                    String.format("Stock insuffisant pour '%s' (disponible : %d)",
                            product.getName(), product.getStockQuantity())
            );
        }
    }

    private Product findActiveProduct(UUID productId) {
        Product p = productRepository.findById(productId)
                .orElseThrow(() -> new ResourceNotFoundException("Produit introuvable"));
        if (p.getStatus() != ProductStatus.APPROVED) {
            throw new BusinessException("Ce produit n'est plus disponible");
        }
        return p;
    }

    private UUID getCurrentUserId() {
        return ((UserPrincipal) SecurityContextHolder.getContext()
                .getAuthentication().getPrincipal()).getId();
    }

    private User userReference(UUID userId) {
        User u = new User();
        u.setId(userId);
        return u;
    }

    private CartDto toCartDto(Cart cart) {
        List<CartItemDto> items = cart.getItems().stream()
                .map(this::toCartItemDto)
                .toList();

        BigDecimal total = items.stream()
                .map(CartItemDto::getSubtotal)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        return CartDto.builder()
                .id(cart.getId())
                .items(items)
                .total(total)
                .itemCount(items.size())
                .build();
    }

    private CartItemDto toCartItemDto(CartItem item) {
        Product p = item.getProduct();
        BigDecimal price = p.getEffectivePrice();
        BigDecimal subtotal = price.multiply(BigDecimal.valueOf(item.getQuantity()));

        String imageUrl = p.getPrimaryImage() != null ? p.getPrimaryImage().getUrl() : null;

        return CartItemDto.builder()
                .id(item.getId())
                .productId(p.getId())
                .productName(p.getName())
                .productImageUrl(imageUrl)
                .unitPrice(price)
                .quantity(item.getQuantity())
                .subtotal(subtotal)
                .build();
    }
}