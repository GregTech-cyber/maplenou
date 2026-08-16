package softwareSolutions.maplenou.security;

import io.jsonwebtoken.*;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Keys;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.util.Date;
import java.util.UUID;

/**
 * Gestion du cycle de vie des tokens JWT :
 *  - Génération à la connexion
 *  - Extraction du sujet (email)
 *  - Validation (signature, expiration, format)
 */
@Slf4j
@Component
public class JwtTokenProvider {

    @Value("${app.jwt.secret}")
    private String jwtSecret;

    @Value("${app.jwt.expiration-ms}")
    private long jwtExpirationMs;

    /**
     * Crée un token JWT signé à partir d'un objet Authentication Spring Security.
     * Le sujet du token est l'adresse e-mail de l'utilisateur.
     *
     * @param authentication objet Authentication valide (post-login)
     * @return token JWT sous forme de chaîne compacte (header.payload.signature)
     */
    public String generateToken(Authentication authentication) {
        UserPrincipal userPrincipal = (UserPrincipal) authentication.getPrincipal();
        return buildToken(userPrincipal.getEmail(), userPrincipal.getId());
    }

    /**
     * Génère un token à partir de l'e-mail directement (utile pour le refresh).
     */
    public String generateTokenFromEmail(String email) {
        return buildToken(email, null);
    }

    private String buildToken(String email, UUID userId) {
        Date now    = new Date();
        Date expiry = new Date(now.getTime() + jwtExpirationMs);

        var builder = Jwts.builder()
                .subject(email)
                .issuedAt(now)
                .expiration(expiry)
                .signWith(getSigningKey());

        // Ajout de l'UUID en claim custom si disponible
        if (userId != null) {
            builder.claim("userId", userId.toString());
        }

        return builder.compact();
    }

    /**
     * Extrait le sujet (e-mail) du token JWT.
     */
    public String getEmailFromToken(String token) {
        return parseClaims(token).getSubject();
    }

    /**
     * Vérifie la signature et la date d'expiration du token.
     * Logue le motif d'échec sans propager l'exception (retourne false).
     *
     * @param token le token JWT à valider
     * @return true si le token est valide, false sinon
     */
    public boolean validateToken(String token) {
        try {
            parseClaims(token);
            return true;
        } catch (MalformedJwtException ex) {
            log.warn("JWT malformé : {}", ex.getMessage());
        } catch (ExpiredJwtException ex) {
            log.warn("JWT expiré : {}", ex.getMessage());
        } catch (UnsupportedJwtException ex) {
            log.warn("JWT non supporté : {}", ex.getMessage());
        } catch (IllegalArgumentException ex) {
            log.warn("JWT vide ou null : {}", ex.getMessage());
        }
        return false;
    }

    private Claims parseClaims(String token) {
        return Jwts.parser()
                .verifyWith(getSigningKey())
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }

    private SecretKey getSigningKey() {
        byte[] keyBytes = Decoders.BASE64.decode(jwtSecret);
        return Keys.hmacShaKeyFor(keyBytes);
    }
}