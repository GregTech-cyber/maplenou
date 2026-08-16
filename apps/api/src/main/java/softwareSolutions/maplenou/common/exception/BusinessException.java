package softwareSolutions.maplenou.common.exception;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ResponseStatus;

/**
 * Exception levée pour toute violation de règle métier.
 * <p>
 * Exemples d'usage :
 * - Un vendeur tente de créer une deuxième boutique
 * - Un prix promotionnel supérieur au prix normal
 * - Un acheteur tente de commander un produit hors stock
 * - Une transition de statut non autorisée
 * <p>
 * Interceptée par GlobalExceptionHandler → retourne un HTTP 400 Bad Request
 * avec le message d'erreur dans ApiResponse.error(message).
 * <p>
 * RuntimeException (unchecked) — pas besoin de la déclarer dans les signatures
 * de méthode, et Spring @Transactional déclenche un rollback automatique.
 */
@ResponseStatus(HttpStatus.BAD_REQUEST)
public class BusinessException extends RuntimeException {

    public BusinessException(String message) {
        super(message);
    }

    public BusinessException(String message, Throwable cause) {
        super(message, cause);
    }
}
