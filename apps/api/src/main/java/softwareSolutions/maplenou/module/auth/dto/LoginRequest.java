package softwareSolutions.maplenou.module.auth.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import lombok.Getter;
import lombok.Setter;

/**
 * Corps de la requête POST /api/auth/login
 */
@Getter
@Setter
public class LoginRequest {

    @NotBlank(message = "L'adresse e-mail est obligatoire")
    @Email(message = "Format d'adresse e-mail invalide")
    private @Getter @Setter String email;

    @NotBlank(message = "Le mot de passe est obligatoire")
    private @Getter @Setter String password;
}