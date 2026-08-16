package softwareSolutions.maplenou.config;

import softwareSolutions.maplenou.security.CustomUserDetailsService;
import softwareSolutions.maplenou.security.JwtAuthenticationFilter;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.AuthenticationProvider;
import org.springframework.security.authentication.dao.DaoAuthenticationProvider;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;

import java.util.List;

/**
 * Configuration centrale de Spring Security pour Ma Kplé nou.
 * <p>
 * Principes appliqués :
 * - Authentification sans état (JWT, pas de session HTTP)
 * - CSRF désactivé (API REST consommée par mobile et SPA)
 * - Autorisation fine par rôle : BUYER, SELLER, ADMIN
 * - Sécurité au niveau des méthodes activée (@PreAuthorize, @Secured)
 */
@Configuration
@EnableWebSecurity
@EnableMethodSecurity           // Active @PreAuthorize sur les méthodes de service
@RequiredArgsConstructor
public class SecurityConfig {

    private final JwtAuthenticationFilter jwtAuthenticationFilter;
    private final CustomUserDetailsService customUserDetailsService;

    // ----------------------------------------------------------------
    // Règles d'accès aux endpoints
    // ----------------------------------------------------------------

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        return http
                .cors(cors -> cors.configurationSource(request -> {
                    CorsConfiguration config = new CorsConfiguration();
                    config.setAllowedOriginPatterns(List.of("*"));
                    config.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS", "PATCH"));
                    config.setAllowedHeaders(List.of("*"));
                    config.setAllowCredentials(true);
                    return config;
                }))

                // Désactiver CSRF (inutile pour une API REST stateless)
                .csrf(AbstractHttpConfigurer::disable)

                // Aucune session HTTP — chaque requête est autonome via JWT
                .sessionManagement(session ->
                        session.sessionCreationPolicy(SessionCreationPolicy.STATELESS)
                )

                // ── Règles d'autorisation ──────────────────────────────
                .authorizeHttpRequests(auth -> auth

                                // Endpoints publics — pas de token requis
                                .requestMatchers("/api/auth/**").permitAll()
                                .requestMatchers(HttpMethod.GET, "/api/products/**").permitAll()
                                .requestMatchers(HttpMethod.GET, "/api/categories/**").permitAll()
                                .requestMatchers(HttpMethod.GET, "/api/shops/**").permitAll()
                                .requestMatchers("/api/payments/callback").permitAll()
                                .requestMatchers(HttpMethod.POST, "/api/payments/webhook/fedapay").permitAll()

                                // Documentation API (Swagger / OpenAPI)
                                .requestMatchers(
                                        "/swagger-ui/**",
                                        "/swagger-ui.html",
                                        "/v3/api-docs/**"
                                ).permitAll()

                                // Endpoints réservés à l'administration
                                .requestMatchers("/api/admin/**").hasRole("ADMIN")

                                // Gestion des boutiques : création réservée aux vendeurs
                                .requestMatchers(HttpMethod.POST, "/api/shops/**").hasRole("SELLER")
                                .requestMatchers(HttpMethod.PUT, "/api/shops/**").hasRole("SELLER")
                                .requestMatchers(HttpMethod.DELETE, "/api/shops/**").hasRole("SELLER")

                                // Gestion des produits : réservée aux vendeurs
                                .requestMatchers(HttpMethod.POST, "/api/products/**").hasRole("SELLER")
                                .requestMatchers(HttpMethod.PUT, "/api/products/**").hasRole("SELLER")
                                .requestMatchers(HttpMethod.DELETE, "/api/products/**").hasRole("SELLER")

                                // Tout le reste nécessite un token valide
                                .anyRequest().authenticated()
                )

                // ── Provider d'authentification ────────────────────────
                .authenticationProvider(authenticationProvider())

                // ── Filtre JWT avant le filtre standard de Spring ──────
                .addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class)

                .build();
    }

    // ----------------------------------------------------------------
    // Beans d'authentification
    // ----------------------------------------------------------------

    /**
     * Provider qui utilise CustomUserDetailsService + BCrypt pour vérifier
     * les credentials lors du login (email + mot de passe).
     */
    @Bean
    public AuthenticationProvider authenticationProvider() {
        DaoAuthenticationProvider provider = new DaoAuthenticationProvider(customUserDetailsService);
        provider.setPasswordEncoder(passwordEncoder());
        return provider;
    }

    /**
     * AuthenticationManager exposé en Bean pour être injecté dans AuthService
     * et déclencher l'authentification manuellement lors du login.
     */
    @Bean
    public AuthenticationManager authenticationManager(
            AuthenticationConfiguration config
    ) throws Exception {
        return config.getAuthenticationManager();
    }

    /**
     * BCrypt avec strength par défaut (10 rounds) — bon équilibre sécurité/performance.
     * Augmenter à 12 si les contraintes hardware le permettent.
     */
    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }
}