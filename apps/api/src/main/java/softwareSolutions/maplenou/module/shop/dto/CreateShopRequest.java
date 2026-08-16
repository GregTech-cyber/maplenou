package softwareSolutions.maplenou.module.shop.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.*;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class CreateShopRequest {

    @NotBlank(message = "Le nom de la boutique est obligatoire")
    @Size(min = 2, max = 100, message = "Le nom doit faire entre 2 et 100 caractères")
    private @Getter @Setter String name;

    @Size(max = 500, message = "La description ne peut pas dépasser 500 caractères")
    private @Getter @Setter String description;
}