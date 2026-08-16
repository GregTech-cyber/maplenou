package softwareSolutions.maplenou.module.notification;

import com.google.firebase.messaging.*;
import com.google.firebase.messaging.Notification;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Map;

@Slf4j
@Service
public class FirebasePushService {

    /**
     * Envoie une notification push à un seul appareil.
     *
     * @param fcmToken    token FCM de l'appareil cible (stocké dans USERS.fcm_token)
     * @param title       titre de la notification
     * @param body        corps du message
     * @param data        données supplémentaires (entityType, entityId, type...)
     */
    public void sendToToken(String fcmToken, String title, String body, Map<String, String> data) {
        if (fcmToken == null || fcmToken.isBlank()) {
            log.warn("Token FCM absent — notification push ignorée");
            return;
        }

        Message message = Message.builder()
                .setToken(fcmToken)
                .setNotification(buildNotification(title, body))
                .putAllData(data)
                .setAndroidConfig(buildAndroidConfig())
                .setApnsConfig(buildApnsConfig())
                .build();

        send(message, fcmToken);
    }

    /**
     * Envoie la même notification à plusieurs appareils en une seule requête FCM.
     * Limite FCM : 500 tokens par appel — on chunk automatiquement.
     *
     * @param fcmTokens liste de tokens FCM (les null/blank sont filtrés)
     * @param title     titre de la notification
     * @param body      corps du message
     * @param data      données supplémentaires
     */
    public void sendToTokens(List<String> fcmTokens, String title, String body, Map<String, String> data) {
        List<String> validTokens = fcmTokens.stream()
                .filter(t -> t != null && !t.isBlank())
                .toList();

        if (validTokens.isEmpty()) {
            log.warn("Aucun token FCM valide pour le broadcast");
            return;
        }

        // Chunk en lots de 500 (limite FCM)
        for (int i = 0; i < validTokens.size(); i += 500) {
            List<String> chunk = validTokens.subList(i, Math.min(i + 500, validTokens.size()));

            MulticastMessage message = MulticastMessage.builder()
                    .addAllTokens(chunk)
                    .setNotification(buildNotification(title, body))
                    .putAllData(data)
                    .setAndroidConfig(buildAndroidConfig())
                    .setApnsConfig(buildApnsConfig())
                    .build();

            sendMulticast(message, chunk.size());
        }
    }

    private Notification buildNotification(String title, String body) {
        return com.google.firebase.messaging.Notification.builder()
                .setTitle(title)
                .setBody(body)
                .build();
    }

    /**
     * Config Android : priorité haute pour les notifications transactionnelles.
     * Le son et le canal sont gérés côté app Flutter.
     */
    private AndroidConfig buildAndroidConfig() {
        return AndroidConfig.builder()
                .setPriority(AndroidConfig.Priority.HIGH)
                .setNotification(
                        AndroidNotification.builder()
                                .setDefaultSound(true)
                                .build()
                )
                .build();
    }

    /**
     * Config iOS (APNs) : badge + son activés par défaut.
     */
    private ApnsConfig buildApnsConfig() {
        return ApnsConfig.builder()
                .setAps(
                        Aps.builder()
                                .setSound("default")
                                .setBadge(1)
                                .build()
                )
                .build();
    }

    private void send(Message message, String token) {
        try {
            String response = FirebaseMessaging.getInstance().send(message);
            log.debug("Push envoyé vers {} → messageId: {}", token.substring(0, 10) + "...", response);
        } catch (FirebaseMessagingException ex) {
            handleFirebaseError(ex, token);
        }
    }

    private void sendMulticast(MulticastMessage message, int count) {
        try {
            BatchResponse response = FirebaseMessaging.getInstance().sendEachForMulticast(message);
            log.info("Broadcast FCM : {}/{} envoyés avec succès", response.getSuccessCount(), count);

            if (response.getFailureCount() > 0) {
                log.warn("{} envois échoués dans ce batch", response.getFailureCount());
            }
        } catch (FirebaseMessagingException ex) {
            log.error("Erreur lors du broadcast FCM : {}", ex.getMessage());
        }
    }

    /**
     * Gère les erreurs FCM courantes.
     * Un token invalide/expiré (UNREGISTERED) indique que l'app a été désinstallée
     * → à terme, il faudrait nettoyer ces tokens en base.
     */
    private void handleFirebaseError(FirebaseMessagingException ex, String token) {
        MessagingErrorCode errorCode = ex.getMessagingErrorCode();

        if (errorCode == MessagingErrorCode.UNREGISTERED ||
                errorCode == MessagingErrorCode.INVALID_ARGUMENT) {
            log.warn("Token FCM invalide ou expiré : {}... — à nettoyer en base",
                    token.substring(0, Math.min(10, token.length())));
        } else {
            log.error("Erreur FCM [{}] : {}", errorCode, ex.getMessage());
        }
    }
}