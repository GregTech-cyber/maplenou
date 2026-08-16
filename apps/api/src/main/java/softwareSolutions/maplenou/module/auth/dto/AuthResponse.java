package softwareSolutions.maplenou.module.auth.dto;

import softwareSolutions.maplenou.common.enums.UserRole;
import lombok.Builder;
import lombok.Getter;

import java.util.UUID;

/**
 * Réponse retournée après un login ou un register réussi.
 * Contient le token JWT et les informations essentielles de l'utilisateur.
 */
@Getter
@Builder
public class AuthResponse {

    private @Getter final String   token;
    private @Getter final String   tokenType;
    private @Getter final UUID     userId;
    private @Getter final String   name;
    private @Getter final String   email;
    private @Getter final UserRole role;
}