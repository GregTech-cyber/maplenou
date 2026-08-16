package softwareSolutions.maplenou.common.response;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.datatype.jsr310.ser.LocalDateTimeSerializer;
import lombok.Getter;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/**
 * Enveloppe standard pour toutes les réponses de l'API.
 * <p>
 * Correctif appliqué :
 * - @JsonSerialize sur timestamp force la sérialisation ISO-8601
 * ("2026-05-31T00:52:28") au lieu du tableau [2026, 5, 31, 0, 52, 28...]
 * que Jackson produit par défaut sans configuration explicite.
 * <p>
 * Structure JSON retournée :
 * {
 * "success"  : true,
 * "message"  : "Connexion réussie",
 * "data"     : { ... },
 * "timestamp": "2026-05-31T00:52:28"
 * }
 */
@Getter
@JsonInclude(JsonInclude.Include.NON_NULL)
public class ApiResponse<T> {

    private final boolean success;
    private final String message;
    private final T data;

    @JsonSerialize(using = LocalDateTimeSerializer.class)
    private final LocalDateTime timestamp;

    private static final DateTimeFormatter FORMATTER =
            DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss");

    private ApiResponse(boolean success, String message, T data) {
        this.success = success;
        this.message = message;
        this.data = data;
        this.timestamp = LocalDateTime.now();
    }

    public static <T> ApiResponse<T> success(String message, T data) {
        return new ApiResponse<>(true, message, data);
    }

    public static <T> ApiResponse<T> success(String message) {
        return new ApiResponse<>(true, message, null);
    }

    public static <T> ApiResponse<T> error(String message) {
        return new ApiResponse<>(false, message, null);
    }
}