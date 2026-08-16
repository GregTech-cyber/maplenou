package softwareSolutions.maplenou.aspect;

import tools.jackson.databind.json.JsonMapper;
import softwareSolutions.maplenou.module.user.User;
import softwareSolutions.maplenou.module.user.UserRepository;
import softwareSolutions.maplenou.security.UserPrincipal;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.aspectj.lang.JoinPoint;
import org.aspectj.lang.annotation.AfterReturning;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.reflect.MethodSignature;
import org.springframework.scheduling.annotation.Async;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;

import java.lang.reflect.Method;
import java.lang.reflect.Parameter;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

/**
 * Aspect d'audit — intercepte les méthodes annotées @Auditable
 * et persiste une entrée dans AUDIT_LOGS après chaque exécution réussie.
 * <p>
 * Principe :
 * - @AfterReturning : on n'audite QUE les succès (pas les exceptions)
 * - @Async          : la persistance est asynchrone pour ne jamais
 * bloquer le thread métier
 * <p>
 * Ce qu'on trace par défaut :
 * - L'utilisateur authentifié (id, email)
 * - L'action (@Auditable.action)
 * - L'entité concernée (type + id)
 * - Les arguments de la méthode (sérialisés JSON, données sensibles exclues)
 * - L'adresse IP du client
 * <p>
 * Exemple d'utilisation :
 *
 * atAuditable(action = "ORDER_CREATED", entityType = "Order")
 * public OrderDto placeOrder(PlaceOrderRequest request) { ... }
 * atAuditable(action = "PRODUCT_DELETED", entityType = "Product", entityIdParam = "productId")
 * public void deleteProduct(UUID productId) { ... }
 */
@Slf4j
@Aspect
@Component
@RequiredArgsConstructor
public class AuditAspect {

    private final AuditLogRepository auditLogRepository;
    private final UserRepository userRepository;
    private final JsonMapper jsonMapper;

    // Noms de paramètres/champs à exclure de la sérialisation JSON
    private static final java.util.Set<String> SENSITIVE_FIELDS = java.util.Set.of(
            "password", "passwordHash", "token", "secret", "fcmToken", "apiKey"
    );

    // ----------------------------------------------------------------
    // Advice principal
    // ----------------------------------------------------------------

    /**
     * Intercepte chaque méthode annotée @Auditable après son exécution réussie.
     * Exécuté de manière asynchrone pour ne pas impacter les performances.
     *
     * @param joinPoint  point de jonction (contexte de la méthode)
     * @param annotation annotation @Auditable lue sur la méthode
     * @param result     valeur de retour de la méthode (null si void)
     */
    @Async
    @AfterReturning(
            pointcut = "@annotation(annotation)",
            returning = "result"
    )
    public void audit(JoinPoint joinPoint, Auditable annotation, Object result) {
        try {
            // 1. Récupérer l'utilisateur authentifié
            User currentUser = resolveCurrentUser();

            // 2. Résoudre l'UUID de l'entité concernée
            UUID entityId = resolveEntityId(joinPoint, annotation, result);

            // 3. Sérialiser les arguments de la méthode (détails de l'action)
            String details = serializeArgs(joinPoint);

            // 4. Récupérer l'IP du client
            String ipAddress = resolveIpAddress();

            // 5. Persister en base
            AuditLog auditLog = AuditLog.builder()
                    .user(currentUser)
                    .action(annotation.action())
                    .entityType(annotation.entityType().isEmpty() ? null : annotation.entityType())
                    .entityId(entityId)
                    .details(details)
                    .ipAddress(ipAddress)
                    .build();

            auditLogRepository.save(auditLog);

            log.debug("[AUDIT] {} → action={}, entity={}({})",
                    currentUser != null ? currentUser.getEmail() : "anonymous",
                    annotation.action(),
                    annotation.entityType(),
                    entityId);

        } catch (Exception ex) {
            // L'audit ne doit JAMAIS faire échouer l'opération métier
            log.error("[AUDIT] Échec de l'enregistrement audit pour {} : {}",
                    annotation.action(), ex.getMessage());
        }
    }

    // ----------------------------------------------------------------
    // Résolution de l'entité UUID
    // ----------------------------------------------------------------

    /**
     * Tente de résoudre l'UUID de l'entité dans cet ordre de priorité :
     * 1. Paramètre de méthode nommé dans @Auditable.entityIdParam
     * 2. getId() sur la valeur de retour (si c'est un DTO/entity)
     * 3. null (entité non identifiable)
     */
    private UUID resolveEntityId(JoinPoint joinPoint, Auditable annotation, Object result) {

        // Priorité 1 : paramètre explicitement nommé
        if (!annotation.entityIdParam().isEmpty()) {
            MethodSignature sig = (MethodSignature) joinPoint.getSignature();
            Method method = sig.getMethod();
            Parameter[] params = method.getParameters();
            Object[] args = joinPoint.getArgs();

            for (int i = 0; i < params.length; i++) {
                if (params[i].getName().equals(annotation.entityIdParam()) &&
                        args[i] instanceof UUID) {
                    return (UUID) args[i];
                }
            }
        }

        // Priorité 2 : getId() sur le retour
        if (result != null) {
            try {
                Object id = result.getClass().getMethod("getId").invoke(result);
                if (id instanceof UUID) return (UUID) id;
            } catch (Exception ignored) {
                // Le DTO n'a pas de getId() — pas grave
            }
        }

        return null;
    }

    // ----------------------------------------------------------------
    // Sérialisation des arguments
    // ----------------------------------------------------------------

    /**
     * Sérialise les arguments de la méthode en JSON pour les détails du log.
     * Les champs sensibles sont filtrés avant sérialisation.
     */
    private String serializeArgs(JoinPoint joinPoint) {
        MethodSignature sig = (MethodSignature) joinPoint.getSignature();
        Parameter[] params = sig.getMethod().getParameters();
        Object[] args = joinPoint.getArgs();

        Map<String, Object> argsMap = new HashMap<>();
        for (int i = 0; i < params.length; i++) {
            String paramName = params[i].getName();
            Object paramVal = args[i];

            // Exclure les paramètres sensibles
            if (SENSITIVE_FIELDS.stream().anyMatch(paramName.toLowerCase()::contains)) {
                argsMap.put(paramName, "[MASKED]");
            } else if (paramVal != null) {
                argsMap.put(paramName, paramVal.toString());
            }
        }

        return jsonMapper.writeValueAsString(argsMap);
    }

    // ----------------------------------------------------------------
    // Résolution de l'utilisateur courant
    // ----------------------------------------------------------------

    private User resolveCurrentUser() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated()) return null;
        if (!(auth.getPrincipal() instanceof UserPrincipal principal)) return null;

        return userRepository.findById(principal.getId()).orElse(null);
    }

    // ----------------------------------------------------------------
    // Résolution de l'IP
    // ----------------------------------------------------------------

    /**
     * Extrait l'IP réelle du client.
     * Tient compte des reverse proxies via X-Forwarded-For.
     */
    private String resolveIpAddress() {
        try {
            ServletRequestAttributes attrs =
                    (ServletRequestAttributes) RequestContextHolder.getRequestAttributes();
            if (attrs == null) return null;

            HttpServletRequest request = attrs.getRequest();
            String forwarded = request.getHeader("X-Forwarded-For");

            if (forwarded != null && !forwarded.isBlank()) {
                // X-Forwarded-For peut contenir plusieurs IPs — prendre la première
                return forwarded.split(",")[0].trim();
            }

            return request.getRemoteAddr();

        } catch (Exception ex) {
            return null;
        }
    }
}
