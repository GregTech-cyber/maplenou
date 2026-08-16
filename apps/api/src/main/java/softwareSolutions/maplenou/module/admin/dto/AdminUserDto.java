package softwareSolutions.maplenou.module.admin.dto;

import softwareSolutions.maplenou.common.enums.UserRole;
import softwareSolutions.maplenou.common.enums.UserStatus;
import softwareSolutions.maplenou.module.user.User;
import lombok.Builder;
import lombok.Getter;

import java.time.LocalDateTime;
import java.util.UUID;

@Getter
@Builder
public class AdminUserDto {

    private final UUID id;
    private final String        name;
    private final String        email;
    private final String        phone;
    private final UserRole role;
    private final UserStatus status;
    //private final String        avatarUrl;
    private final LocalDateTime createdAt;
    private final LocalDateTime updatedAt;

    public static AdminUserDto from(User u) {
        return AdminUserDto.builder()
                .id(u.getId())
                .name(u.getName())
                .email(u.getEmail())
                .phone(u.getPhone())
                .role(u.getRole())
                .status(u.getStatus())
                //.avatarUrl(u.getAvatarUrl())
                .createdAt(u.getCreatedAt())
                .updatedAt(u.getUpdatedAt())
                .build();
    }
}
