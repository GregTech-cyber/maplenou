package softwareSolutions.maplenou.module.notification;

import softwareSolutions.maplenou.common.response.ApiResponse;
import softwareSolutions.maplenou.module.notification.dto.*;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import softwareSolutions.maplenou.module.notification.dto.NotificationDto;
import softwareSolutions.maplenou.module.notification.dto.NotificationSummaryDto;
import softwareSolutions.maplenou.module.notification.dto.SendNotificationRequest;

import java.util.UUID;

@RestController
@RequestMapping("/api/notifications")
@RequiredArgsConstructor
@Tag(name = "Notifications", description = "Centre de notifications in-app")
public class NotificationController {

    private final NotificationService notificationService;

    @GetMapping
    @Operation(
            summary = "Mes notifications",
            description = "Retourne toutes les notifications paginées, les plus récentes en premier",
            security = @SecurityRequirement(name = "bearerAuth")
    )
    public ResponseEntity<ApiResponse<Page<NotificationDto>>> getMyNotifications(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        Pageable pageable = PageRequest.of(page, size);
        return ResponseEntity.ok(
                ApiResponse.success("Notifications récupérées",
                        notificationService.getMyNotifications(pageable))
        );
    }

    @GetMapping("/unread")
    @Operation(summary = "Notifications non lues", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Page<NotificationDto>>> getUnread(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        Pageable pageable = PageRequest.of(page, size);
        return ResponseEntity.ok(
                ApiResponse.success("Notifications non lues récupérées",
                        notificationService.getMyUnread(pageable))
        );
    }

    @GetMapping("/unread/count")
    @Operation(summary = "Compteur de non-lues", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<NotificationSummaryDto>> getUnreadCount() {
        return ResponseEntity.ok(
                ApiResponse.success("Compteur récupéré", notificationService.getUnreadCount())
        );
    }

    @PatchMapping("/{id}/read")
    @Operation(summary = "Marquer comme lue", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Void>> markAsRead(@PathVariable UUID id) {
        notificationService.markAsRead(id);
        return ResponseEntity.ok(ApiResponse.success("Notification marquée comme lue"));
    }

    @PatchMapping("/read-all")
    @Operation(summary = "Tout marquer comme lu", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Void>> markAllAsRead() {
        int count = notificationService.markAllAsRead();
        return ResponseEntity.ok(
                ApiResponse.success(count + " notification(s) marquée(s) comme lue(s)")
        );
    }

    @PostMapping("/admin/send")
    @PreAuthorize("hasRole('ADMIN')")
    @Operation(
            summary = "Envoi admin (ciblé ou broadcast)",
            description = "Envoie une notification à un utilisateur ou à tous. userId null = broadcast.",
            security = @SecurityRequirement(name = "bearerAuth")
    )
    public ResponseEntity<ApiResponse<Void>> adminSend(
            @Valid @RequestBody SendNotificationRequest request
    ) {
        notificationService.adminSend(request);
        return ResponseEntity.ok(ApiResponse.success("Notification envoyée"));
    }
}