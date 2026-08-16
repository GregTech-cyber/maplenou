package softwareSolutions.maplenou.module.product.dto;

import softwareSolutions.maplenou.common.enums.ProductStatus;
import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

@Getter
@Builder
public class ProductDto {

    private @Getter UUID id;
    private @Getter String name;
    private @Getter String description;
    private @Getter BigDecimal price;
    private @Getter BigDecimal discountPrice;
    private @Getter BigDecimal effectivePrice;  // Prix final (avec ou sans promo)
    private @Getter Integer stockQuantity;
    private @Getter ProductStatus status;

    private @Getter UUID shopId;
    private @Getter String shopName;

    private @Getter UUID categoryId;
    private @Getter String categoryName;

    private @Getter String primaryImageUrl;
    private @Getter List<ProductImageDto> images;

    private @Getter LocalDateTime createdAt;
    private @Getter LocalDateTime updatedAt;
}
