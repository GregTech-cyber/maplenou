package softwareSolutions.maplenou.module.admin.dto;

import softwareSolutions.maplenou.common.enums.ProductStatus;
import softwareSolutions.maplenou.module.product.Product;
import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

@Getter
@Builder
public class AdminProductDto {
    private final UUID id;
    private final String name;
    private final String description;
    private final BigDecimal price;
    private final BigDecimal discountPrice;
    private final BigDecimal effectivePrice;
    private final int stockQuantity;
    private final ProductStatus status;
    private final UUID shopId;
    private final String shopName;
    private final UUID sellerId;
    private final String sellerName;
    private final String sellerEmail;
    private final UUID categoryId;
    private final String categoryName;
    private final String primaryImageUrl;
    private final LocalDateTime createdAt;
    private final LocalDateTime updatedAt;

    public static AdminProductDto from(Product p) {
        return AdminProductDto.builder()
                .id(p.getId())
                .name(p.getName())
                .description(p.getDescription())
                .price(p.getPrice())
                .discountPrice(p.getDiscountPrice())
                .effectivePrice(p.getEffectivePrice())
                .stockQuantity(p.getStockQuantity())
                .status(p.getStatus())
                .shopId(p.getShop().getId())
                .shopName(p.getShop().getName())
                .sellerId(p.getShop().getSeller().getId())
                .sellerName(p.getShop().getSeller().getName())
                .sellerEmail(p.getShop().getSeller().getEmail())
                .categoryId(p.getCategory().getId())
                .categoryName(p.getCategory().getName())
                .primaryImageUrl(p.getPrimaryImage() != null ? p.getPrimaryImage().getUrl() : null)
                .createdAt(p.getCreatedAt())
                .updatedAt(p.getUpdatedAt())
                .build();
    }
}