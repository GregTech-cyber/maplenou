package softwareSolutions.maplenou.module.user;

import softwareSolutions.maplenou.common.exception.ResourceNotFoundException;
import softwareSolutions.maplenou.common.response.ApiResponse;
import softwareSolutions.maplenou.security.UserPrincipal;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/users")
@RequiredArgsConstructor
public class UserController {

    private final UserRepository userRepository;

    @PatchMapping("/me/fcm-token")
    public ResponseEntity<ApiResponse<Void>> updateFcmToken(
            @AuthenticationPrincipal UserPrincipal currentUser,
            @RequestBody Map<String, String> body
    ) {
        String fcmToken = body.get("fcmToken");
        if (fcmToken == null || fcmToken.isBlank()) {
            return ResponseEntity.badRequest()
                    .body(ApiResponse.error("fcmToken est requis"));
        }

        User user = userRepository.findById(currentUser.getId())
                .orElseThrow(() -> new ResourceNotFoundException("User", currentUser.getId()));

        user.setFcmToken(fcmToken);
        userRepository.save(user);

        return ResponseEntity.ok(ApiResponse.success("Token FCM mis à jour"));
    }
}