package softwareSolutions.maplenou.aspect;

import java.lang.annotation.*;

/**
 * Marque une méthode de service pour qu'elle soit tracée dans AUDIT_LOGS.
 * <p>
 * Usage :
 *
 * atAuditable(action = "ORDER_CREATED", entityType = "Order")
 * public OrderDto placeOrder(PlaceOrderRequest request) { ... }
 * <p>
 * AuditAspect intercepte la méthode, récupère l'utilisateur connecté,
 * sérialise les arguments et persiste une ligne dans AUDIT_LOGS.
 * <p>
 * entityIdParam : nom du paramètre ou de la valeur retournée d'où extraire
 * l'UUID de l'entité. Si vide, AuditAspect tente de l'extraire du retour.
 */
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
@Documented
public @interface Auditable {

    /**
     * Libellé de l'action — ex: "ORDER_CREATED", "PRODUCT_DELETED"
     */
    String action();

    /**
     * Type de l'entité concernée — ex: "Order", "Product", "Shop"
     */
    String entityType() default "";

    /**
     * Nom du paramètre de méthode contenant l'UUID de l'entité.
     * Si vide, l'UUID est extrait de la valeur de retour (getId()).
     * Ex: entityIdParam = "productId" → prend le paramètre UUID productId
     */
    String entityIdParam() default "";
}
