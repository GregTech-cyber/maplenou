package softwareSolutions.maplenou.module.auth.dto;

import softwareSolutions.maplenou.common.enums.UserRole;
import jakarta.validation.constraints.*;
import lombok.Getter;
import lombok.Setter;

/**
 * Corps de la requête POST /api/auth/register
 */
@Getter
@Setter
public class RegisterRequest {

    @NotBlank(message = "Le nom est obligatoire")
    @Size(min = 2, max = 255, message = "Le nom doit contenir entre 2 et 255 caractères")
    private @Getter @Setter String name;

    @NotBlank(message = "L'adresse e-mail est obligatoire")
    @Email(message = "Format d'adresse e-mail invalide")
    private @Getter @Setter String email;

    @NotBlank(message = "Le mot de passe est obligatoire")
    @Size(min = 8, message = "Le mot de passe doit contenir au moins 8 caractères")
    private @Getter @Setter String password;

    @Pattern(regexp = "^\\+?[0-9]{8,15}$", message = "Numéro de téléphone invalide")
    private @Getter @Setter String phone;

    @NotNull(message = "Le rôle est obligatoire")
    private @Getter @Setter UserRole role;
}