package softwareSolutions.maplenou.aspect;

import lombok.extern.slf4j.Slf4j;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Pointcut;
import org.aspectj.lang.reflect.MethodSignature;
import org.springframework.stereotype.Component;

import java.util.Arrays;

/**
 * Aspect de logging automatique pour toute la couche service.
 * <p>
 * Ce qu'il fait sur CHAQUE méthode publique des services :
 * 1. Log l'entrée (nom de la méthode + arguments)
 * 2. Mesure le temps d'exécution
 * 3. Log la sortie (valeur de retour ou exception)
 * 4. Alerte si une méthode dépasse un seuil de durée (slow query warning)
 * <p>
 * Aucune modification de code nécessaire dans les services — tout est
 * géré ici de manière transversale.
 * <p>
 * Niveaux de log utilisés :
 * - DEBUG : entrée/sortie normale (désactivé en prod, activé en dev)
 * - WARN  : méthode lente (> SLOW_THRESHOLD_MS)
 * - ERROR : exception non gérée
 */
@Slf4j
@Aspect
@Component
public class LoggingAspect {

    /**
     * Seuil au-delà duquel une méthode est considérée lente (en ms)
     */
    private static final long SLOW_THRESHOLD_MS = 1000L;

    // ----------------------------------------------------------------
    // Pointcuts
    // ----------------------------------------------------------------

    /**
     * Toutes les méthodes publiques des classes annotées @Service
     * dans le package com.makplenou.
     */
    @Pointcut("within(@org.springframework.stereotype.Service *) " +
            "&& within(com.makplenou..*)")
    public void serviceLayer() {
    }

    /**
     * Toutes les méthodes publiques des classes annotées @RestController.
     */
    @Pointcut("within(@org.springframework.web.bind.annotation.RestController *) " +
            "&& within(com.makplenou..*)")
    public void controllerLayer() {
    }

    // ----------------------------------------------------------------
    // Advice : @Around sur la couche service
    // ----------------------------------------------------------------

    /**
     * Intercepte chaque appel de service, logue l'entrée/sortie et mesure la durée.
     */
    @Around("serviceLayer()")
    public Object logServiceMethod(ProceedingJoinPoint joinPoint) throws Throwable {
        MethodSignature signature = (MethodSignature) joinPoint.getSignature();
        String className = signature.getDeclaringType().getSimpleName();
        String methodName = signature.getName();

        // ── Entrée ──────────────────────────────────────────────────
        if (log.isDebugEnabled()) {
            String args = formatArgs(joinPoint.getArgs());
            log.debug("→ {}.{}({})", className, methodName, args);
        }

        long start = System.currentTimeMillis();

        try {
            Object result = joinPoint.proceed();
            long elapsed = System.currentTimeMillis() - start;

            // ── Sortie normale ──────────────────────────────────────
            if (log.isDebugEnabled()) {
                log.debug("← {}.{} terminé en {}ms", className, methodName, elapsed);
            }

            // ── Alerte méthode lente ────────────────────────────────
            if (elapsed > SLOW_THRESHOLD_MS) {
                log.warn("⚠ Méthode lente détectée : {}.{} — {}ms (seuil : {}ms)",
                        className, methodName, elapsed, SLOW_THRESHOLD_MS);
            }

            return result;

        } catch (Exception ex) {
            long elapsed = System.currentTimeMillis() - start;

            // ── Sortie sur exception ────────────────────────────────
            log.error("✗ {}.{} a levé une exception après {}ms : [{}] {}",
                    className, methodName, elapsed,
                    ex.getClass().getSimpleName(), ex.getMessage());

            throw ex; // On repropage — GlobalExceptionHandler prend le relai
        }
    }

    // ----------------------------------------------------------------
    // Advice : @Around sur la couche controller (niveau INFO uniquement)
    // ----------------------------------------------------------------

    /**
     * Logue les appels entrants sur les controllers (méthode + durée).
     * Utile pour tracer les requêtes HTTP sans activer le debug Spring MVC.
     */
    @Around("controllerLayer()")
    public Object logControllerMethod(ProceedingJoinPoint joinPoint) throws Throwable {
        MethodSignature signature = (MethodSignature) joinPoint.getSignature();
        String className = signature.getDeclaringType().getSimpleName();
        String methodName = signature.getName();

        long start = System.currentTimeMillis();

        try {
            Object result = joinPoint.proceed();
            long elapsed = System.currentTimeMillis() - start;

            log.info("[HTTP] {}.{} → {}ms", className, methodName, elapsed);
            return result;

        } catch (Exception ex) {
            long elapsed = System.currentTimeMillis() - start;
            log.warn("[HTTP] {}.{} → ERREUR après {}ms : {}",
                    className, methodName, elapsed, ex.getMessage());
            throw ex;
        }
    }

    // ----------------------------------------------------------------
    // Helper : formatage des arguments
    // ----------------------------------------------------------------

    /**
     * Formate les arguments d'une méthode pour le log.
     * Masque les données sensibles connues (mot de passe, token).
     */
    private String formatArgs(Object[] args) {
        if (args == null || args.length == 0) return "";

        return Arrays.stream(args)
                .map(arg -> {
                    if (arg == null) return "null";

                    String str = arg.toString();

                    // Masquer les valeurs sensibles
                    if (isSensitive(arg.getClass().getSimpleName())) {
                        return arg.getClass().getSimpleName() + "[MASKED]";
                    }

                    // Tronquer les longues chaînes
                    return str.length() > 200 ? str.substring(0, 200) + "..." : str;
                })
                .reduce((a, b) -> a + ", " + b)
                .orElse("");
    }

    /**
     * Retourne true si le type contient des données sensibles à masquer.
     */
    private boolean isSensitive(String typeName) {
        return typeName.toLowerCase().contains("password") ||
                typeName.toLowerCase().contains("login") ||
                typeName.toLowerCase().contains("register") ||
                typeName.toLowerCase().contains("token") ||
                typeName.toLowerCase().contains("credential");
    }
}
