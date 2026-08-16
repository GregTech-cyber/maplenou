package softwareSolutions.maplenou.config;

import com.cloudinary.Cloudinary;
import com.cloudinary.utils.ObjectUtils;
import softwareSolutions.maplenou.common.exception.BusinessException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.Map;
import java.util.UUID;

/**
 * Service centralisé pour les opérations Cloudinary.
 *
 * Responsabilités :
 *  - Upload d'images dans un dossier organisé par entité
 *  - Suppression par public_id (nettoyage lors de la suppression d'un produit)
 *
 * La configuration (cloud name, api key, api secret) est injectée
 * depuis application.yml via CloudinaryConfig.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class CloudinaryService {

    private final Cloudinary cloudinary;

    // Taille maximale autorisée : 5 Mo
    private static final long MAX_FILE_SIZE = 5 * 1024 * 1024;

    // Types MIME acceptés
    private static final java.util.Set<String> ALLOWED_TYPES = java.util.Set.of(
            "image/jpeg", "image/png", "image/webp"
    );

    // ----------------------------------------------------------------
    // Upload
    // ----------------------------------------------------------------

    /**
     * Uploade une image dans Cloudinary.
     *
     * @param file   fichier image reçu du client
     * @param folder sous-dossier Cloudinary (ex: "products", "shops")
     * @return Map contenant "url" (URL HTTPS) et "public_id"
     * @throws BusinessException si le fichier est invalide ou l'upload échoue
     */
    public Map<String, String> upload(MultipartFile file, String folder) {
        validate(file);

        try {
            String publicId = folder + "/" + UUID.randomUUID();

            @SuppressWarnings("unchecked")
            Map<String, Object> result = cloudinary.uploader().upload(
                    file.getBytes(),
                    ObjectUtils.asMap(
                            "public_id",     publicId,
                            "folder",        "makplenou/" + folder,
                            "overwrite",     true,
                            "resource_type", "image"
                            // Transformation automatique : redimensionnement et qualité optimisés
                            // Transformation supprimée
                    )
            );

            String url      = (String) result.get("secure_url");
            String uploadedPublicId = (String) result.get("public_id");

            log.info("Image uploadée sur Cloudinary : {}", uploadedPublicId);
            return Map.of("url", url, "public_id", uploadedPublicId);

        } catch (IOException ex) {
            log.error("Échec de l'upload Cloudinary : {}", ex.getMessage());
            throw new BusinessException("Impossible d'uploader l'image. Veuillez réessayer.");
        }
    }

    // ----------------------------------------------------------------
    // Suppression
    // ----------------------------------------------------------------

    /**
     * Supprime une image de Cloudinary par son public_id.
     * Les erreurs sont loguées mais ne propagent pas d'exception
     * (la suppression est un effet de bord non bloquant).
     *
     * @param publicId identifiant Cloudinary de l'image
     */
    public void delete(String publicId) {
        if (publicId == null || publicId.isBlank()) return;

        try {
            cloudinary.uploader().destroy(publicId, ObjectUtils.emptyMap());
            log.info("Image supprimée de Cloudinary : {}", publicId);
        } catch (IOException ex) {
            log.warn("Échec de la suppression Cloudinary pour {} : {}", publicId, ex.getMessage());
        }
    }

    // ----------------------------------------------------------------
    // Validation
    // ----------------------------------------------------------------

    private void validate(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new BusinessException("Le fichier image est vide ou absent");
        }
        if (file.getSize() > MAX_FILE_SIZE) {
            throw new BusinessException("L'image ne doit pas dépasser 5 Mo");
        }
        if (!ALLOWED_TYPES.contains(file.getContentType())) {
            throw new BusinessException(
                    "Format non supporté. Utilisez JPEG, PNG ou WebP"
            );
        }
    }
}
