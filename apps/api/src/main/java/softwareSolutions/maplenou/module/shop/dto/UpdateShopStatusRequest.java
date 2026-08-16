package softwareSolutions.maplenou.module.shop.dto;

import softwareSolutions.maplenou.common.enums.ShopStatus;
import lombok.*;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class UpdateShopStatusRequest {

    @jakarta.validation.constraints.NotNull(message = "Le statut est obligatoire")
    private @Getter @Setter ShopStatus status;
}
