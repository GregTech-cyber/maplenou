package softwareSolutions.maplenou.module.product.dto;

import jakarta.validation.constraints.*;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;
import java.util.UUID;

@Getter
@Setter
public class CreateProductRequest {

    @NotNull(message = "L'identifiant de la boutique est obligatoire")
    private @Getter @Setter UUID shopId;

    @NotNull(message = "La catégorie est obligatoire")
    private @Getter @Setter UUID categoryId;

    @NotBlank(message = "Le nom du produit est obligatoire")
    @Size(max = 255, message = "Le nom ne peut pas dépasser 255 caractères")
    private @Getter @Setter String name;

    @Size(max = 5000, message = "La description ne peut pas dépasser 5000 caractères")
    private @Getter @Setter String description;

    @NotNull(message = "Le prix est obligatoire")
    @DecimalMin(value = "0.01", message = "Le prix doit être supérieur à 0")
    @Digits(integer = 8, fraction = 2, message = "Format de prix invalide")
    private @Getter @Setter BigDecimal price;

    @DecimalMin(value = "0.01", message = "Le prix promotionnel doit être supérieur à 0")
    @Digits(integer = 8, fraction = 2)
    private @Getter @Setter BigDecimal discountPrice;  // Optionnel

    @NotNull(message = "La quantité en stock est obligatoire")
    @Min(value = 0, message = "Le stock ne peut pas être négatif")
    private @Getter @Setter Integer stockQuantity;
}