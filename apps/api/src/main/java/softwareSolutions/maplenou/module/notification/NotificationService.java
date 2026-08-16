package softwareSolutions.maplenou.module.notification;

import softwareSolutions.maplenou.common.enums.NotificationType;
import softwareSolutions.maplenou.common.exception.ResourceNotFoundException;
import softwareSolutions.maplenou.module.notification.dto.*;
import softwareSolutions.maplenou.module.notification.dto.NotificationDto;
import softwareSolutions.maplenou.module.notification.dto.NotificationSummaryDto;
import softwareSolutions.maplenou.module.notification.dto.SendNotificationRequest;
import softwareSolutions.maplenou.module.user.User;
import softwareSolutions.maplenou.module.user.UserRepository;
import softwareSolutions.maplenou.security.UserPrincipal;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.scheduling.annotation.Async;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class NotificationService {

    private final NotificationRepository notificationRepository;
    private final UserRepository         userRepository;
    private final FirebasePushService    firebasePushService;

    /**
     * Envoie une notification push et la persiste en base.
     * Exécutée de manière asynchrone pour ne pas bloquer l'appelant.
     *
     * @param userId     destinataire
     * @param title      titre de la notification
     * @param body       corps du message
     * @param type       type métier (ORDER_CONFIRMED, NEW_ORDER_RECEIVED, etc.)
     * @param entityType type de l'entité liée (ex: "ORDER") — pour navigation Flutter
     * @param entityId   ID de l'entité liée
     */
    @Async
    @Transactional
    public void send(UUID userId, String title, String body,
                     NotificationType type, String entityType, UUID entityId) {

        User user = userRepository.findById(userId).orElse(null);
        if (user == null) {
            log.warn("Notification ignorée — utilisateur {} introuvable", userId);
            return;
        }

        // 1. Persister en base (in-app)
        Notification notification = Notification.builder()
                .user(user)
                .title(title)
                .body(body)
                .type(type)
                .entityType(entityType)
                .entityId(entityId)
                .build();

        notificationRepository.save(notification);

        // 2. Envoyer le push Firebase si l'utilisateur a un token
        if (user.getFcmToken() != null) {
            Map<String, String> data = buildDataPayload(type, entityType, entityId);
            firebasePushService.sendToToken(user.getFcmToken(), title, body, data);
        }

        log.debug("Notification [{}] envoyée à l'utilisateur {}", type, userId);
    }

    /**
     * Broadcast à une liste d'utilisateurs (ex: promotion pour tous les acheteurs).
     * Persiste UNE notification par utilisateur + envoie les pushs en batch.
     */
    @Async
    @Transactional
    public void broadcast(List<UUID> userIds, String title, String body, NotificationType type) {
        List<User> users = userRepository.findAllById(userIds);

        // 1. Persister une notification par utilisateur
        List<Notification> notifications = users.stream()
                .map(user -> Notification.builder()
                        .user(user)
                        .title(title)
                        .body(body)
                        .type(type)
                        .build())
                .toList();
        notificationRepository.saveAll(notifications);

        // 2. Envoyer les pushs en batch
        List<String> tokens = users.stream()
                .map(User::getFcmToken)
                .toList();

        Map<String, String> data = buildDataPayload(type, null, null);
        firebasePushService.sendToTokens(tokens, title, body, data);

        log.info("Broadcast [{}] envoyé à {} utilisateurs", type, users.size());
    }

    /** Toutes les notifications de l'utilisateur connecté (paginées) */
    @Transactional(readOnly = true)
    public Page<NotificationDto> getMyNotifications(Pageable pageable) {
        UUID userId = getCurrentUserId();
        return notificationRepository
                .findByUserIdOrderByCreatedAtDesc(userId, pageable)
                .map(this::toDto);
    }

    /** Notifications non lues uniquement */
    @Transactional(readOnly = true)
    public Page<NotificationDto> getMyUnread(Pageable pageable) {
        UUID userId = getCurrentUserId();
        return notificationRepository
                .findByUserIdAndReadFalseOrderByCreatedAtDesc(userId, pageable)
                .map(this::toDto);
    }

    /** Nombre de notifications non lues (pour le badge) */
    @Transactional(readOnly = true)
    public NotificationSummaryDto getUnreadCount() {
        UUID userId = getCurrentUserId();
        long count = notificationRepository.countByUserIdAndReadFalse(userId);
        return new NotificationSummaryDto(count);
    }

    /** Marquer une notification comme lue */
    @Transactional
    public void markAsRead(UUID notificationId) {
        UUID userId = getCurrentUserId();
        int updated = notificationRepository.markAsRead(notificationId, userId);
        if (updated == 0) {
            throw new ResourceNotFoundException("Notification introuvable");
        }
    }

    /** Marquer toutes les notifications comme lues */
    @Transactional
    public int markAllAsRead() {
        UUID userId = getCurrentUserId();
        return notificationRepository.markAllAsRead(userId);
    }

    /**
     * Envoi manuel par un admin (ciblé ou broadcast).
     * Si userId est null → broadcast à tous les utilisateurs actifs.
     */
    @Transactional
    public void adminSend(SendNotificationRequest request) {
        if (request.getUserId() != null) {
            // Envoi ciblé
            send(
                    request.getUserId(),
                    request.getTitle(),
                    request.getBody(),
                    request.getType(),
                    request.getEntityType(),
                    request.getEntityId()
            );
        } else {
            // Broadcast : charge tous les IDs utilisateurs actifs
            List<UUID> allUserIds = userRepository.findAll()
                    .stream()
                    .map(User::getId)
                    .toList();
            broadcast(allUserIds, request.getTitle(), request.getBody(), request.getType());
        }
    }

    /**
     * Construit le payload data FCM — ces clés sont lues par l'app Flutter
     * pour décider vers quel écran naviguer à l'ouverture de la notif.
     */
    private Map<String, String> buildDataPayload(
            NotificationType type, String entityType, UUID entityId
    ) {
        Map<String, String> data = new HashMap<>();
        data.put("notificationType", type.name());
        if (entityType != null) data.put("entityType", entityType);
        if (entityId   != null) data.put("entityId",   entityId.toString());
        return data;
    }

    private UUID getCurrentUserId() {
        UserPrincipal principal = (UserPrincipal) SecurityContextHolder
                .getContext()
                .getAuthentication()
                .getPrincipal();
        return principal.getId();
    }

    private NotificationDto toDto(Notification n) {
        return NotificationDto.builder()
                .id(n.getId())
                .title(n.getTitle())
                .body(n.getBody())
                .type(n.getType())
                .entityType(n.getEntityType())
                .entityId(n.getEntityId())
                .read(n.isRead())
                .createdAt(n.getCreatedAt())
                .build();
    }
}