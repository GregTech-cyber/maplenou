package softwareSolutions.maplenou.module.admin.dto;

import softwareSolutions.maplenou.common.enums.ShopStatus;
import softwareSolutions.maplenou.module.shop.Shop;
import lombok.Builder;
import lombok.Getter;

import java.time.LocalDateTime;
import java.util.UUID;

@Getter
@Builder
public class AdminShopDto {

    private final UUID id;
    private final String        name;
    private final String        description;
    private final String        logoUrl;
    private final String        bannerUrl;
    private final ShopStatus status;
    private final UUID          sellerId;
    private final String        sellerName;
    private final String        sellerEmail;
    private final LocalDateTime createdAt;
    private final LocalDateTime updatedAt;

    public static AdminShopDto from(Shop s) {
        return AdminShopDto.builder()
                .id(s.getId())
                .name(s.getName())
                .description(s.getDescription())
                .logoUrl(s.getLogoUrl())
                .bannerUrl(s.getBannerUrl())
                .status(s.getStatus())
                .sellerId(s.getSeller().getId())
                .sellerName(s.getSeller().getName())
                .sellerEmail(s.getSeller().getEmail())
                .createdAt(s.getCreatedAt())
                .updatedAt(s.getUpdatedAt())
                .build();
    }
}

