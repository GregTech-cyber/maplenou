package softwareSolutions.maplenou.security;

import softwareSolutions.maplenou.module.user.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Implémentation de UserDetailsService utilisée par Spring Security
 * pour charger un utilisateur depuis la base de données lors de l'authentification.
 */
@Service
@RequiredArgsConstructor
public class CustomUserDetailsService implements UserDetailsService {

    private final UserRepository userRepository;

    /**
     * Appelé automatiquement par Spring Security au moment de la validation
     * des credentials (login) ou de la vérification du token JWT.
     *
     * @param email adresse e-mail de l'utilisateur (username au sens Spring)
     * @return UserDetails utilisé pour la vérification du mot de passe et des rôles
     * @throws UsernameNotFoundException si aucun compte n'existe pour cet e-mail
     */
    @Override
    @Transactional(readOnly = true)
    public UserDetails loadUserByUsername(String email) throws UsernameNotFoundException {
        return userRepository.findByEmail(email)
                .map(UserPrincipal::fromUser)
                .orElseThrow(() -> new UsernameNotFoundException(
                        "Aucun utilisateur trouvé pour l'adresse : " + email
                ));
    }
}