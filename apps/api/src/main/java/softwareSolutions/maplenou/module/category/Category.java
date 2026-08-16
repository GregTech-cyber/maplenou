package softwareSolutions.maplenou.module.category;

import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.UuidGenerator;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Entity
@Table(name = "CATEGORIES")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Category {

    @Id
    @UuidGenerator
    @Column(updatable = false, nullable = false)
    private @Getter @Setter UUID id;

    /** Catégorie parente (null = catégorie racine) */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "parent_id")
    private @Getter @Setter Category parent;

    /** Sous-catégories directes */
    @OneToMany(mappedBy = "parent", cascade = CascadeType.ALL, fetch = FetchType.LAZY)
    @Builder.Default
    private @Getter @Setter List<Category> children = new ArrayList<>();

    @Column(nullable = false)
    private @Getter @Setter String name;

    @Column(unique = true, nullable = false)
    private @Getter @Setter String slug;

    @Column(name = "icon_url")
    private @Getter @Setter String iconUrl;
}