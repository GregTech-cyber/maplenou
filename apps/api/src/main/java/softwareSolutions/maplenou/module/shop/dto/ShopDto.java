package softwareSolutions.maplenou.module.shop.dto;

import softwareSolutions.maplenou.common.enums.ShopStatus;
import lombok.Builder;
import lombok.Getter;

import java.time.LocalDateTime;
import java.util.UUID;

@Getter
@Builder
public class ShopDto {
    private @Getter UUID id;
    private @Getter UUID sellerId;
    private @Getter String sellerName;
    private @Getter String name;
    private @Getter String description;
    private @Getter String logoUrl;
    private @Getter String bannerUrl;
    private @Getter ShopStatus status;
    private @Getter LocalDateTime createdAt;
    private @Getter LocalDateTime updatedAt;
}
