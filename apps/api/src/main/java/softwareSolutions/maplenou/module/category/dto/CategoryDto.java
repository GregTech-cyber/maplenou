package softwareSolutions.maplenou.module.category.dto;

import softwareSolutions.maplenou.module.category.Category;
import lombok.Builder;
import lombok.Getter;

import java.util.List;
import java.util.UUID;

@Getter
@Builder
public class CategoryDto {
    private UUID id;
    private String name;
    private String slug;
    private String iconUrl;
    private UUID parentId;
    private List<CategoryDto> children;

    public static CategoryDto from(Category c) {
        return CategoryDto.builder()
                .id(c.getId())
                .name(c.getName())
                .slug(c.getSlug())
                .iconUrl(c.getIconUrl())
                .parentId(c.getParent() != null ? c.getParent().getId() : null)
                .children(c.getChildren() != null
                        ? c.getChildren().stream().map(CategoryDto::from).toList()
                        : List.of())
                .build();
    }
}