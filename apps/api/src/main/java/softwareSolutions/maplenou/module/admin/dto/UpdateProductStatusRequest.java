package softwareSolutions.maplenou.module.admin.dto;

import softwareSolutions.maplenou.common.enums.ProductStatus;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;

@Getter
public class UpdateProductStatusRequest {
    @NotNull(message = "Le statut est obligatoire")
    private ProductStatus status;
}