package softwareSolutions.maplenou.module.notification.dto;

import lombok.AllArgsConstructor;
import lombok.Getter;

@Getter
@AllArgsConstructor
public class NotificationSummaryDto {
    private @Getter long unreadCount;
}
