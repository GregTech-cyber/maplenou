package softwareSolutions.maplenou.module.user;

import softwareSolutions.maplenou.common.enums.UserRole;
import softwareSolutions.maplenou.common.enums.UserStatus;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.annotations.UuidGenerator;

import java.sql.Types;
import java.time.LocalDateTime;
import java.util.UUID;

@Entity
@Table(name = "USERS")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class User {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    @Column(nullable = false)
    @JdbcTypeCode(Types.VARCHAR)
    private @Getter @Setter String name;

    @JdbcTypeCode(Types.VARCHAR)
    @Column(unique = true, nullable = false)
    private @Getter @Setter String email;

    @Column(name = "password_hash", nullable = false)
    private @Getter @Setter String passwordHash;

    @Column(length = 50)
    private @Getter @Setter String phone;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private @Getter @Setter UserRole role;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private @Getter @Setter UserStatus status = UserStatus.ACTIVE;

    @Column(name = "fcm_token")
    private @Getter @Setter String fcmToken;

    @Column(name = "created_at", updatable = false)
    private @Getter @Setter LocalDateTime createdAt;

    @Column(name = "updated_at")
    private @Getter @Setter LocalDateTime updatedAt;

    @Column(name = "trust_score")
    @Builder.Default
    private @Getter @Setter int trustScore = 0;  // 0 = nouveau, 100 = fiable

    @Column(name = "approved_products_count")
    @Builder.Default
    private @Getter @Setter int approvedProductsCount = 0;

    @Column(name = "rejected_products_count")
    @Builder.Default
    private @Getter @Setter int rejectedProductsCount = 0;

    @Column(name = "suspended_products_count")
    @Builder.Default
    private @Getter @Setter int suspendedProductsCount = 0;

    @PrePersist
    protected void onCreate() {
        this.createdAt = LocalDateTime.now();
        this.updatedAt = LocalDateTime.now();
    }

    @PreUpdate
    protected void onUpdate() {
        this.updatedAt = LocalDateTime.now();
    }
}