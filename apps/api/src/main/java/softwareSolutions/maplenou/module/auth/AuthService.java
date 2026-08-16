package softwareSolutions.maplenou.module.auth;

import softwareSolutions.maplenou.aspect.Auditable;
import softwareSolutions.maplenou.common.enums.UserRole;
import softwareSolutions.maplenou.common.enums.UserStatus;
import softwareSolutions.maplenou.common.exception.BusinessException;
import softwareSolutions.maplenou.module.auth.dto.AuthResponse;
import softwareSolutions.maplenou.module.auth.dto.LoginRequest;
import softwareSolutions.maplenou.module.auth.dto.RegisterRequest;
import softwareSolutions.maplenou.module.user.User;
import softwareSolutions.maplenou.module.user.UserRepository;
import softwareSolutions.maplenou.security.JwtTokenProvider;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Service métier du module d'authentification.
 *
 * Responsabilités :
 *  - Inscription d'un nouvel utilisateur (register)
 *  - Authentification et génération du token JWT (login)
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AuthService {

    private final AuthenticationManager authenticationManager;
    private final UserRepository        userRepository;
    private final PasswordEncoder       passwordEncoder;
    private final JwtTokenProvider      jwtTokenProvider;

    /**
     * Authentifie un utilisateur avec son email et mot de passe.
     * Spring Security vérifie les credentials via DaoAuthenticationProvider.
     *
     * @param request corps de la requête (email + password)
     * @return AuthResponse contenant le token JWT et les infos utilisateur
     * @throws org.springframework.security.core.AuthenticationException si credentials invalides
     */
    @Transactional(readOnly = true)
    public AuthResponse login(LoginRequest request) {
        // 1. Déléguer la vérification des credentials à Spring Security
        //    → appelle CustomUserDetailsService + BCrypt sous le capot
        Authentication authentication = authenticationManager.authenticate(
                new UsernamePasswordAuthenticationToken(
                        request.getEmail(),
                        request.getPassword()
                )
        );

        // 2. Générer le token JWT à partir de l'objet Authentication validé
        String token = jwtTokenProvider.generateToken(authentication);

        // 3. Récupérer l'utilisateur pour enrichir la réponse
        User user = userRepository.findByEmail(request.getEmail())
                .orElseThrow(() -> new BusinessException("Utilisateur introuvable"));

        log.info("Connexion réussie pour : {}", user.getEmail());

        return buildAuthResponse(token, user);
    }

    /**
     * Inscrit un nouvel utilisateur après vérification des contraintes métier.
     * Le mot de passe est hashé avec BCrypt avant la persistance.
     *
     * @param request corps de la requête (name, email, password, role)
     * @return AuthResponse avec token JWT (connexion automatique après inscription)
     * @throws BusinessException si l'adresse e-mail est déjà utilisée
     * @throws BusinessException si le rôle ADMIN est demandé publiquement
     */
    @Auditable(action = "USER_REGISTERED", entityType = "User")
    @Transactional
    public AuthResponse register(RegisterRequest request) {
        // 1. Vérifier l'unicité de l'e-mail
        if (userRepository.existsByEmail(request.getEmail())) {
            throw new BusinessException(
                    "Un compte existe déjà avec l'adresse : " + request.getEmail()
            );
        }

        // 2. Empêcher la création d'un compte ADMIN via l'API publique
        if (request.getRole() == UserRole.ADMIN) {
            throw new BusinessException(
                    "La création d'un compte administrateur n'est pas autorisée via cette API"
            );
        }

        // 3. Construire et persister le nouvel utilisateur
        User user = User.builder()
                .name(request.getName())
                .email(request.getEmail())
                .passwordHash(passwordEncoder.encode(request.getPassword()))
                .phone(request.getPhone())
                .role(request.getRole())
                .status(UserStatus.ACTIVE)
                .build();

        userRepository.save(user);
        log.info("Nouvel utilisateur enregistré : {} ({})", user.getEmail(), user.getRole());

        // 4. Générer un token JWT directement (connexion automatique post-inscription)
        String token = jwtTokenProvider.generateTokenFromEmail(user.getEmail());

        return buildAuthResponse(token, user);
    }

    private AuthResponse buildAuthResponse(String token, User user) {
        return AuthResponse.builder()
                .token(token)
                .tokenType("Bearer")
                .userId(user.getId())
                .name(user.getName())
                .email(user.getEmail())
                .role(user.getRole())
                .build();
    }
}