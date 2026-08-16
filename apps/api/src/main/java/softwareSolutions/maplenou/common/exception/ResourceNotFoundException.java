package softwareSolutions.maplenou.common.exception;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ResponseStatus;

import java.util.UUID;

/**
 * Exception levée quand une ressource demandée est introuvable en base.
 *
 * Exemples d'usage :
 *  - findById() sur un Product, Order, Shop, User retourne Optional.empty()
 *  - Un ID passé en paramètre ne correspond à aucun enregistrement
 *
 * Interceptée par GlobalExceptionHandler → retourne un HTTP 404 Not Found.
 *
 * Deux constructeurs de confort :
 *  - ResourceNotFoundException("Produit introuvable")
 *  - ResourceNotFoundException("Product", productId)  → "Product [uuid] introuvable"
 */
@ResponseStatus(HttpStatus.NOT_FOUND)
public class ResourceNotFoundException extends RuntimeException {

    /**
     * Message libre.
     * Ex : throw new ResourceNotFoundException("Boutique introuvable");
     */
    public ResourceNotFoundException(String message) {
        super(message);
    }

    /**
     * Message structuré : type + UUID.
     * Ex : throw new ResourceNotFoundException("Product", productId);
     * →   "Product [3f2a...] introuvable"
     */
    public ResourceNotFoundException(String resourceName, UUID resourceId) {
        super(String.format("%s [%s] introuvable", resourceName, resourceId));
    }

    /**
     * Message structuré : type + champ + valeur.
     * Ex : throw new ResourceNotFoundException("User", "email", "greg@example.com");
     * →   "User avec email=greg@example.com introuvable"
     */
    public ResourceNotFoundException(String resourceName, String fieldName, Object fieldValue) {
        super(String.format("%s avec %s=%s introuvable", resourceName, fieldName, fieldValue));
    }
}
