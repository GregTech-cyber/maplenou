package softwareSolutions.maplenou.config;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.io.ClassPathResource;

import jakarta.annotation.PostConstruct;
import java.io.IOException;
import java.io.InputStream;

/**
 * Initialise le SDK Firebase Admin au démarrage de l'application.
 *
 * Le fichier de credentials est un JSON de compte de service Firebase.
 * Il peut être fourni de deux façons :
 *
 *   1. Fichier dans le classpath (src/main/resources/firebase-service-account.json)
 *      → Usage local / dev uniquement. Ne jamais committer ce fichier.
 *
 *   2. Variable d'environnement GOOGLE_APPLICATION_CREDENTIALS pointant
 *      vers le chemin du fichier → Usage recommandé en production.
 *
 * Le SDK est initialisé une seule fois (guard FirebaseApp.getApps().isEmpty()).
 */
@Slf4j
@Configuration
public class FirebaseConfig {

    @Value("${app.firebase.credentials-path:firebase-service-account.json}")
    private String credentialsPath;

    @Value("${app.firebase.project-id}")
    private String projectId;

    @PostConstruct
    public void initialize() {
        if (!FirebaseApp.getApps().isEmpty()) {
            log.info("Firebase déjà initialisé — skip");
            return;
        }

        try {
            InputStream serviceAccount = new ClassPathResource(credentialsPath).getInputStream();

            FirebaseOptions options = FirebaseOptions.builder()
                    .setCredentials(GoogleCredentials.fromStream(serviceAccount))
                    .setProjectId(projectId)
                    .build();

            FirebaseApp.initializeApp(options);
            log.info("Firebase Admin SDK initialisé avec succès (projet : {})", projectId);

        } catch (IOException ex) {
            log.error(
                    "Impossible de charger les credentials Firebase depuis '{}' : {}",
                    credentialsPath, ex.getMessage()
            );
            throw new IllegalStateException("Échec de l'initialisation Firebase", ex);
        }
    }
}
