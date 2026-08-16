package softwareSolutions.maplenou.module.order;

import softwareSolutions.maplenou.common.enums.PaymentMethod;
import softwareSolutions.maplenou.common.enums.PaymentStatus;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UuidGenerator;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

@Entity
@Table(name = "TRANSACTIONS")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Transaction {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "order_id", nullable = false)
    private @Getter @Setter Order order;

    @Column(nullable = false, precision = 12, scale = 2)
    private @Getter @Setter BigDecimal amount;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private @Getter @Setter PaymentMethod method;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private @Getter @Setter PaymentStatus status = PaymentStatus.PENDING;

    /** Référence retournée par le prestataire (FedaPay ID, Stripe PI ID…) */
    @Column(name = "provider_reference")
    private @Getter @Setter String providerReference;

    /** Réponse brute du prestataire (JSON) */
    @Column(name = "provider_response", columnDefinition = "TEXT")
    private @Getter @Setter String providerResponse;

    @Column(name = "created_at", updatable = false)
    private @Getter @Setter LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        this.createdAt = LocalDateTime.now();
    }
}
