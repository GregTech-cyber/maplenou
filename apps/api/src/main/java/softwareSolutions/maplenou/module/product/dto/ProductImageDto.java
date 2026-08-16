package softwareSolutions.maplenou.module.product.dto;

import lombok.Builder;
import lombok.Getter;

import java.util.UUID;

@Getter
@Builder
public class ProductImageDto {
    private @Getter UUID id;
    private @Getter String url;
    private @Getter boolean primary;
}