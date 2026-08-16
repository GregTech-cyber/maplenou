package softwareSolutions.maplenou.module.shop;

import softwareSolutions.maplenou.common.response.ApiResponse;
import softwareSolutions.maplenou.module.shop.dto.*;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.web.PageableDefault;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import softwareSolutions.maplenou.module.shop.dto.*;

import java.util.UUID;

/**
 * Contrôleur REST du module boutique.
 * <p>
 * Endpoints publics   : GET /api/shops/**
 * Endpoints vendeur   : POST/PUT /api/shops/my/**   (SELLER)
 * Endpoints admin     : PATCH    /api/shops/{id}/** (ADMIN)
 */
@RestController
@RequestMapping("/api/shops")
@RequiredArgsConstructor
public class ShopController {

    private final ShopService shopService;

    /**
     * Liste toutes les boutiques approuvées (paginée)
     */
    @GetMapping
    public ResponseEntity<ApiResponse<Page<ShopSummaryDto>>> getApprovedShops(
            @PageableDefault(size = 20) Pageable pageable) {
        return ResponseEntity.ok(
                ApiResponse.success("Boutiques récupérées",
                        shopService.getApprovedShops(pageable))
        );
    }

    /**
     * Détail d'une boutique par ID
     */
    @GetMapping("/{shopId}")
    public ResponseEntity<ApiResponse<ShopDto>> getShopById(@PathVariable UUID shopId) {
        return ResponseEntity.ok(
                ApiResponse.success("Boutique récupérée", shopService.getShopById(shopId))
        );
    }

    /**
     * Récupère la boutique du vendeur connecté
     */
    @GetMapping("/my")
    @PreAuthorize("hasRole('SELLER')")
    public ResponseEntity<ApiResponse<ShopDto>> getMyShop() {
        return ResponseEntity.ok(
                ApiResponse.success("Boutique récupérée", shopService.getMyShop())
        );
    }

    /**
     * Crée la boutique du vendeur connecté
     */
    @PostMapping
    @PreAuthorize("hasRole('SELLER')")
    public ResponseEntity<ApiResponse<ShopDto>> createShop(
            @Valid @RequestBody CreateShopRequest request) {
        return ResponseEntity.ok(
                ApiResponse.success("Boutique créée — en attente d'approbation",
                        shopService.createShop(request))
        );
    }

    /**
     * Met à jour les infos textuelles de la boutique
     */
    @PutMapping("/my")
    @PreAuthorize("hasRole('SELLER')")
    public ResponseEntity<ApiResponse<ShopDto>> updateShop(
            @Valid @RequestBody UpdateShopRequest request) {
        return ResponseEntity.ok(
                ApiResponse.success("Boutique mise à jour", shopService.updateShop(request))
        );
    }

    /**
     * Upload du logo.
     * Utilise multipart/form-data — champ "file".
     */
    @PostMapping(value = "/my/logo", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasRole('SELLER')")
    public ResponseEntity<ApiResponse<ShopDto>> uploadLogo(
            @RequestPart("file") MultipartFile file) {
        return ResponseEntity.ok(
                ApiResponse.success("Logo mis à jour", shopService.uploadLogo(file))
        );
    }

    /**
     * Upload de la bannière.
     * Utilise multipart/form-data — champ "file".
     */
    @PostMapping(value = "/my/banner", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasRole('SELLER')")
    public ResponseEntity<ApiResponse<ShopDto>> uploadBanner(
            @RequestPart("file") MultipartFile file) {
        return ResponseEntity.ok(
                ApiResponse.success("Bannière mise à jour", shopService.uploadBanner(file))
        );
    }

    /**
     * Liste toutes les boutiques (tous statuts)
     */
    @GetMapping("/admin/all")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<ApiResponse<Page<ShopSummaryDto>>> getAllShops(
            @PageableDefault(size = 20) Pageable pageable) {
        return ResponseEntity.ok(
                ApiResponse.success("Toutes les boutiques", shopService.getAllShops(pageable))
        );
    }

    /**
     * Approuve, suspend ou rejette une boutique
     */
    @PatchMapping("/admin/{shopId}/status")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<ApiResponse<ShopDto>> updateShopStatus(
            @PathVariable UUID shopId,
            @Valid @RequestBody UpdateShopStatusRequest request) {
        return ResponseEntity.ok(
                ApiResponse.success("Statut boutique mis à jour",
                        shopService.updateShopStatus(shopId, request))
        );
    }
}
