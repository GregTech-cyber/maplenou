package softwareSolutions.maplenou.module.notification.dto;

import softwareSolutions.maplenou.common.enums.NotificationType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;
import lombok.Setter;

import java.util.UUID;

@Getter
@Setter
public class SendNotificationRequest {

    private @Getter @Setter UUID userId;     // null = broadcast

    @NotBlank(message = "Le titre est obligatoire")
    private @Getter @Setter String title;

    @NotBlank(message = "Le corps du message est obligatoire")
    private @Getter @Setter String body;

    @NotNull(message = "Le type est obligatoire")
    private @Getter @Setter NotificationType type;

    private @Getter @Setter String entityType;
    private @Getter @Setter UUID   entityId;
}