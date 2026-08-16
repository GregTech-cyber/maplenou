package softwareSolutions.maplenou.module.product;

import softwareSolutions.maplenou.common.response.ApiResponse;
import softwareSolutions.maplenou.module.product.dto.*;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import softwareSolutions.maplenou.module.product.dto.CreateProductRequest;
import softwareSolutions.maplenou.module.product.dto.ProductDto;
import softwareSolutions.maplenou.module.product.dto.ProductImageDto;
import softwareSolutions.maplenou.module.product.dto.UpdateProductRequest;

import java.util.UUID;

@RestController
@RequestMapping("/api/products")
@RequiredArgsConstructor
@Tag(name = "Produits", description = "Gestion du catalogue de produits")
public class ProductController {

    private final ProductService productService;

    @GetMapping
    @Operation(summary = "Catalogue produits", description = "Liste paginée des produits actifs")
    public ResponseEntity<ApiResponse<Page<ProductDto>>> getCatalogue(
            @RequestParam(required = false) String keyword,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(defaultValue = "createdAt,desc") String sort
    ) {
        Pageable pageable = buildPageable(page, size, sort);
        Page<ProductDto> products = productService.getPublicCatalogue(keyword, pageable);
        return ResponseEntity.ok(ApiResponse.success("Catalogue récupéré", products));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Détail d'un produit")
    public ResponseEntity<ApiResponse<ProductDto>> getProduct(@PathVariable UUID id) {
        return ResponseEntity.ok(
                ApiResponse.success("Produit récupéré", productService.getPublicProduct(id))
        );
    }

    @GetMapping("/category/{categoryId}")
    @Operation(summary = "Produits par catégorie")
    public ResponseEntity<ApiResponse<Page<ProductDto>>> getByCategory(
            @PathVariable UUID categoryId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        Pageable pageable = PageRequest.of(page, size, Sort.by("createdAt").descending());
        return ResponseEntity.ok(
                ApiResponse.success("Produits récupérés", productService.getByCategory(categoryId, pageable))
        );
    }

    @GetMapping("/shop/{shopId}")
    @Operation(summary = "Produits d'une boutique")
    public ResponseEntity<ApiResponse<Page<ProductDto>>> getByShop(
            @PathVariable UUID shopId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        Pageable pageable = PageRequest.of(page, size, Sort.by("createdAt").descending());
        return ResponseEntity.ok(
                ApiResponse.success("Produits récupérés", productService.getPublicProductsByShop(shopId, pageable))
        );
    }

    /**
     * Mes produits en tant que vendeur (tous statuts)
     */
    @GetMapping("/me")
    @PreAuthorize("hasRole('SELLER')")
    @Operation(summary = "Mes produits", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Page<ProductDto>>> getMyProducts(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        Pageable pageable = PageRequest.of(page, size, Sort.by("createdAt").descending());
        return ResponseEntity.ok(
                ApiResponse.success("Produits récupérés", productService.getMyProducts(pageable))
        );
    }

    /**
     * Créer un produit
     */
    @PostMapping
    @PreAuthorize("hasRole('SELLER')")
    @Operation(summary = "Créer un produit", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<ProductDto>> createProduct(
            @Valid @RequestBody CreateProductRequest request
    ) {
        ProductDto created = productService.createProduct(request);
        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(ApiResponse.success("Produit créé avec succès", created));
    }

    /**
     * Modifier un produit
     */
    @PutMapping("/{id}")
    @PreAuthorize("hasRole('SELLER')")
    @Operation(summary = "Modifier un produit", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<ProductDto>> updateProduct(
            @PathVariable UUID id,
            @Valid @RequestBody UpdateProductRequest request
    ) {
        return ResponseEntity.ok(
                ApiResponse.success("Produit mis à jour", productService.updateProduct(id, request))
        );
    }

    /**
     * Supprimer un produit
     */
    @DeleteMapping("/{id}")
    @PreAuthorize("hasRole('SELLER')")
    @Operation(summary = "Supprimer un produit", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Void>> deleteProduct(@PathVariable UUID id) {
        productService.deleteProduct(id);
        return ResponseEntity.ok(ApiResponse.success("Produit supprimé"));
    }

    /**
     * Ajoute une image à un produit.
     * Accepte un fichier multipart (JPEG, PNG, WebP — max 5 Mo).
     */
    @PostMapping(value = "/{id}/images", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasRole('SELLER')")
    @Operation(summary = "Ajouter une image", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<ProductImageDto>> addImage(
            @PathVariable UUID id,
            @RequestPart("file") MultipartFile file,
            @RequestParam(defaultValue = "false") boolean setPrimary
    ) {
        ProductImageDto image = productService.addImage(id, file, setPrimary);
        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(ApiResponse.success("Image ajoutée", image));
    }

    /**
     * Supprime une image d'un produit
     */
    @DeleteMapping("/{id}/images/{imageId}")
    @PreAuthorize("hasRole('SELLER')")
    @Operation(summary = "Supprimer une image", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Void>> deleteImage(
            @PathVariable UUID id,
            @PathVariable UUID imageId
    ) {
        productService.deleteImage(id, imageId);
        return ResponseEntity.ok(ApiResponse.success("Image supprimée"));
    }

    private Pageable buildPageable(int page, int size, String sort) {
        String[] parts = sort.split(",");
        String property = parts[0];
        Sort.Direction dir = parts.length > 1 && parts[1].equalsIgnoreCase("asc")
                ? Sort.Direction.ASC
                : Sort.Direction.DESC;
        return PageRequest.of(page, size, Sort.by(dir, property));
    }
}