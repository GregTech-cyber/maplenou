package softwareSolutions.maplenou.module.product.dto;

import softwareSolutions.maplenou.common.enums.ProductStatus;
import jakarta.validation.constraints.*;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Corps de la requête PUT /api/products/{id}
 * Tous les champs sont optionnels — seuls les non-null seront mis à jour.
 */
@Getter
@Setter
public class UpdateProductRequest {

    @Size(max = 255)
    private @Getter @Setter String name;

    @Size(max = 5000)
    private @Getter @Setter String description;

    @DecimalMin(value = "0.01")
    @Digits(integer = 8, fraction = 2)
    private @Getter @Setter BigDecimal price;

    @DecimalMin(value = "0.01")
    @Digits(integer = 8, fraction = 2)
    private @Getter @Setter BigDecimal discountPrice;

    @Min(0)
    private @Getter @Setter Integer stockQuantity;

    private @Getter @Setter ProductStatus status;

    private @Getter @Setter UUID categoryId;
}
