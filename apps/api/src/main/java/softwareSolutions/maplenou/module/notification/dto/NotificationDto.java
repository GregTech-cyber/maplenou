package softwareSolutions.maplenou.module.notification.dto;

import softwareSolutions.maplenou.common.enums.NotificationType;
import lombok.Builder;
import lombok.Getter;

import java.time.LocalDateTime;
import java.util.UUID;

@Getter
@Builder
public class NotificationDto {
    private @Getter UUID id;
    private @Getter String title;
    private @Getter String body;
    private @Getter NotificationType type;
    private @Getter String entityType;   // ex: "ORDER", "PRODUCT"
    private @Getter UUID entityId;     // pour la navigation Flutter
    private @Getter boolean read;
    private @Getter LocalDateTime createdAt;
}
