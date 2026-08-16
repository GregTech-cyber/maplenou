package softwareSolutions.maplenou.module.admin.dto;

import softwareSolutions.maplenou.aspect.AuditLog;
import lombok.Builder;
import lombok.Getter;

import java.time.LocalDateTime;
import java.util.UUID;

@Getter
@Builder
public class AdminAuditLogDto {

    private final UUID id;
    private final UUID          userId;
    private final String        userEmail;
    private final String        action;
    private final String        entityType;
    private final UUID          entityId;
    private final String        details;
    private final String        ipAddress;
    private final LocalDateTime createdAt;

    public static AdminAuditLogDto from(AuditLog log) {
        return AdminAuditLogDto.builder()
                .id(log.getId())
                .userId(log.getUser() != null ? log.getUser().getId() : null)
                .userEmail(log.getUser() != null ? log.getUser().getEmail() : null)
                .action(log.getAction())
                .entityType(log.getEntityType())
                .entityId(log.getEntityId())
                .details(log.getDetails())
                .ipAddress(log.getIpAddress())
                .createdAt(log.getCreatedAt())
                .build();
    }
}
