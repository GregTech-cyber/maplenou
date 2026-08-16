package softwareSolutions.maplenou.module.admin.dto;

import lombok.Getter;

/**
 * Requête générique utilisée par tous les endpoints de changement de statut.
 * Le type T est l'enum concerné : UserStatus, ShopStatus, OrderStatus…
 * <p>
 * Exemple body JSON :
 * { "status": "SUSPENDED" }
 */
@Getter
public class StatusRequest<T> {
    private T status;
}
