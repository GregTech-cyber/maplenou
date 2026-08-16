package softwareSolutions.maplenou.module.shop.dto;

import softwareSolutions.maplenou.common.enums.ShopStatus;
import lombok.Builder;
import lombok.Getter;

import java.util.UUID;

@Getter
@Builder
public class ShopSummaryDto {
    private @Getter UUID id;
    private @Getter String name;
    private @Getter String logoUrl;
    private @Getter ShopStatus status;
}
