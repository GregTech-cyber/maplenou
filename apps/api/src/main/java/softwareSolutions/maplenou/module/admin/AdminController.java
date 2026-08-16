package softwareSolutions.maplenou.module.admin;

import org.springframework.data.web.PageableDefault;
import softwareSolutions.maplenou.aspect.Auditable;
import softwareSolutions.maplenou.common.enums.*;
import softwareSolutions.maplenou.common.enums.*;
import softwareSolutions.maplenou.common.exception.BusinessException;
import softwareSolutions.maplenou.common.exception.ResourceNotFoundException;
import softwareSolutions.maplenou.common.response.ApiResponse;
import softwareSolutions.maplenou.aspect.AuditLog;
import softwareSolutions.maplenou.aspect.AuditLogRepository;
import softwareSolutions.maplenou.module.admin.dto.*;
import softwareSolutions.maplenou.module.admin.dto.*;
import softwareSolutions.maplenou.module.category.Category;
import softwareSolutions.maplenou.module.category.CategoryRepository;
import softwareSolutions.maplenou.module.category.dto.CategoryDto;
import softwareSolutions.maplenou.module.category.dto.CategoryRequest;
import softwareSolutions.maplenou.module.order.Order;
import softwareSolutions.maplenou.module.order.OrderRepository;
import softwareSolutions.maplenou.module.product.ProductRepository;
import softwareSolutions.maplenou.module.product.ProductService;
import softwareSolutions.maplenou.module.shop.ShopRepository;
import softwareSolutions.maplenou.module.order.TransactionRepository;
import softwareSolutions.maplenou.module.user.User;
import softwareSolutions.maplenou.module.user.UserRepository;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.*;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Slf4j
@RestController
@RequestMapping("/api/admin")
@PreAuthorize("hasRole('ADMIN')")
@RequiredArgsConstructor
@Tag(name = "Administration", description = "Endpoints réservés aux administrateurs")
public class AdminController {

    private final UserRepository userRepository;
    private final ShopRepository shopRepository;
    private final OrderRepository orderRepository;
    private final ProductRepository productRepository;
    private final TransactionRepository transactionRepository;
    private final AuditLogRepository auditLogRepository;
    private final CategoryRepository categoryRepository;
    private final ProductService productService;

    @GetMapping("/stats")
    @Operation(summary = "Statistiques dashboard", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<DashboardStatsDto>> getStats() {
        long totalUsers = userRepository.count();
        long totalShops = shopRepository.count();
        long pendingShops = shopRepository.countByStatus(ShopStatus.PENDING);
        long totalOrders = orderRepository.count();
        long totalProducts = productRepository.count();

        BigDecimal totalRevenue = transactionRepository.sumCompletedAmount()
                .orElse(BigDecimal.ZERO);
        BigDecimal revenueThisMonth = transactionRepository.sumCompletedAmountThisMonth()
                .orElse(BigDecimal.ZERO);
        long ordersThisMonth = orderRepository.countThisMonth();
        long newUsersThisMonth = userRepository.countThisMonth();

        Map<String, BigDecimal> monthlyRevenue = getLastSixMonthsRevenue();

        DashboardStatsDto stats = new DashboardStatsDto(
                totalUsers, totalShops, pendingShops,
                totalOrders, totalProducts,
                totalRevenue, revenueThisMonth,
                ordersThisMonth, newUsersThisMonth,
                monthlyRevenue
        );

        return ResponseEntity.ok(ApiResponse.success("Statistiques récupérées", stats));
    }

    private Map<String, BigDecimal> getLastSixMonthsRevenue() {
        Map<String, BigDecimal> result = new LinkedHashMap<>();
        LocalDate now = LocalDate.now();

        for (int i = 5; i >= 0; i--) {
            LocalDate month = now.minusMonths(i);
            String monthKey = month.getMonth().toString().substring(0, 3) + " " + month.getYear();
            BigDecimal revenue = transactionRepository.sumCompletedByMonth(
                    month.getYear(),
                    month.getMonthValue()
            ).orElse(BigDecimal.ZERO);
            result.put(monthKey, revenue);
        }
        return result;
    }

    @GetMapping("/users")
    @Operation(summary = "Liste des utilisateurs", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Page<AdminUserDto>>> getUsers(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(required = false) UserRole role,
            @RequestParam(required = false) UserStatus status,
            @RequestParam(required = false) String search
    ) {
        Pageable pageable = PageRequest.of(page, size, Sort.by("createdAt").descending());
        Page<User> users = userRepository.findWithFilters(role, status, search, pageable);
        Page<AdminUserDto> dtos = users.map(AdminUserDto::from);
        return ResponseEntity.ok(ApiResponse.success("Utilisateurs récupérés", dtos));
    }

    @PatchMapping("/users/{id}/status")
    @Auditable(action = "USER_STATUS_CHANGED", entityType = "User", entityIdParam = "id")
    @Operation(summary = "Modifier le statut d'un utilisateur", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<AdminUserDto>> updateUserStatus(
            @PathVariable UUID id,
            @RequestBody StatusRequest<UserStatus> request
    ) {
        User user = userRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("User", id));

        // Empêcher la suspension d'un autre admin
        if (user.getRole() == UserRole.ADMIN) {
            throw new BusinessException("Impossible de modifier le statut d'un administrateur");
        }

        user.setStatus(request.getStatus());
        userRepository.save(user);

        return ResponseEntity.ok(ApiResponse.success("Statut mis à jour", AdminUserDto.from(user)));
    }

    @GetMapping("/orders")
    @Operation(summary = "Liste de toutes les commandes", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Page<AdminOrderDto>>> getOrders(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(required = false) OrderStatus status
    ) {
        Pageable pageable = PageRequest.of(page, size, Sort.by("createdAt").descending());
        Page<AdminOrderDto> dtos = orderRepository
                .findAllWithItemsAndStatus(status, pageable)
                .map(AdminOrderDto::from);
        return ResponseEntity.ok(ApiResponse.success("Commandes récupérées", dtos));
    }

    @PatchMapping("/orders/{id}/status")
    @Auditable(action = "ORDER_STATUS_CHANGED", entityType = "Order", entityIdParam = "id")
    @Operation(summary = "Mettre à jour le statut d'une commande", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<AdminOrderDto>> updateOrderStatus(
            @PathVariable UUID id,
            @RequestBody StatusRequest<OrderStatus> request
    ) {
        Order order = orderRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Order", id));

        validateOrderTransition(order.getStatus(), request.getStatus());
        order.setStatus(request.getStatus());
        orderRepository.save(order);

        return ResponseEntity.ok(ApiResponse.success("Statut commande mis à jour", AdminOrderDto.from(order)));
    }

    @GetMapping("/transactions")
    @Operation(summary = "Liste de toutes les transactions", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Page<AdminTransactionDto>>> getTransactions(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(required = false) PaymentStatus status,
            @RequestParam(required = false) PaymentMethod method
    ) {
        Pageable pageable = PageRequest.of(page, size, Sort.by("createdAt").descending());
        Page<AdminTransactionDto> dtos = transactionRepository
                .findWithFilters(status, method, pageable)
                .map(AdminTransactionDto::from);
        return ResponseEntity.ok(ApiResponse.success("Transactions récupérées", dtos));
    }

    @GetMapping("/audit-logs")
    @Operation(summary = "Journal d'audit", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Page<AdminAuditLogDto>>> getAuditLogs(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(required = false) String action,
            @RequestParam(required = false) String entityType
    ) {
        Pageable pageable = PageRequest.of(page, size, Sort.by("createdAt").descending());
        Page<AuditLog> logs = auditLogRepository.findWithFilters(action, entityType, pageable);
        Page<AdminAuditLogDto> dtos = logs.map(AdminAuditLogDto::from);
        return ResponseEntity.ok(ApiResponse.success("Logs récupérés", dtos));
    }

    private void validateShopTransition(ShopStatus current, ShopStatus next) {
        boolean valid = switch (current) {
            case PENDING -> next == ShopStatus.APPROVED || next == ShopStatus.SUSPENDED;
            case APPROVED -> next == ShopStatus.SUSPENDED;
            case SUSPENDED -> next == ShopStatus.APPROVED;
            case REJECTED -> next == ShopStatus.APPROVED;
        };
        if (!valid) throw new BusinessException(
                "Transition invalide : " + current + " → " + next
        );
    }

    private void validateOrderTransition(OrderStatus current, OrderStatus next) {
        boolean valid = switch (current) {
            case PENDING -> next == OrderStatus.CONFIRMED;
            case CONFIRMED -> next == OrderStatus.PROCESSING;
            case PROCESSING -> next == OrderStatus.SHIPPED;
            case SHIPPED -> next == OrderStatus.DELIVERED;
            default -> false;
        };
        if (!valid) throw new BusinessException(
                "Transition invalide : " + current + " → " + next
        );
    }

    @GetMapping("/categories")
    @Operation(summary = "Liste toutes les catégories (arbre complet)")
    public ResponseEntity<ApiResponse<List<CategoryDto>>> getCategories() {
        List<CategoryDto> dtos = categoryRepository.findAllWithChildren()
                .stream()
                .map(CategoryDto::from)
                .toList();
        return ResponseEntity.ok(ApiResponse.success("Catégories récupérées", dtos));
    }

    @PostMapping("/categories")
    @Auditable(action = "CATEGORY_CREATED", entityType = "Category")
    @Operation(summary = "Créer une catégorie")
    public ResponseEntity<ApiResponse<CategoryDto>> createCategory(
            @Valid @RequestBody CategoryRequest request
    ) {
        if (categoryRepository.existsBySlug(request.getSlug())) {
            throw new BusinessException("Un slug identique existe déjà : " + request.getSlug());
        }

        Category parent = null;
        if (request.getParentId() != null) {
            parent = categoryRepository.findById(request.getParentId())
                    .orElseThrow(() -> new ResourceNotFoundException("Category", request.getParentId()));
        }

        Category category = Category.builder()
                .name(request.getName())
                .slug(request.getSlug())
                .iconUrl(request.getIconUrl())
                .parent(parent)
                .build();

        Category saved = categoryRepository.save(category);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.success("Catégorie créée", CategoryDto.from(saved)));
    }

    @PutMapping("/categories/{id}")
    @Auditable(action = "CATEGORY_UPDATED", entityType = "Category", entityIdParam = "id")
    @Operation(summary = "Modifier une catégorie")
    public ResponseEntity<ApiResponse<CategoryDto>> updateCategory(
            @PathVariable UUID id,
            @Valid @RequestBody CategoryRequest request
    ) {
        Category category = categoryRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Category", id));

        category.setName(request.getName());
        category.setSlug(request.getSlug());
        category.setIconUrl(request.getIconUrl());

        if (request.getParentId() != null) {
            Category parent = categoryRepository.findById(request.getParentId())
                    .orElseThrow(() -> new ResourceNotFoundException("Category", request.getParentId()));
            category.setParent(parent);
        }

        return ResponseEntity.ok(
                ApiResponse.success("Catégorie mise à jour", CategoryDto.from(categoryRepository.save(category)))
        );
    }

    @DeleteMapping("/categories/{id}")
    @Auditable(action = "CATEGORY_DELETED", entityType = "Category", entityIdParam = "id")
    @Operation(summary = "Supprimer une catégorie")
    public ResponseEntity<ApiResponse<Void>> deleteCategory(@PathVariable UUID id) {
        if (!categoryRepository.existsById(id)) {
            throw new ResourceNotFoundException("Category", id);
        }
        // RESTRICT côté SQL — si des produits utilisent cette catégorie, ça échouera proprement
        categoryRepository.deleteById(id);
        return ResponseEntity.ok(ApiResponse.success("Catégorie supprimée"));
    }

    //Produits
    @GetMapping("/products")
    @Operation(summary = "Liste tous les produits (admin)", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<Page<AdminProductDto>>> getAllProducts(
            @RequestParam(required = false) ProductStatus status,
            @RequestParam(required = false) String keyword,
            @PageableDefault(size = 20, sort = "createdAt", direction = Sort.Direction.DESC) Pageable pageable
    ) {
        Page<AdminProductDto> products = productService.getAllProductsForAdmin(status, keyword, pageable);
        return ResponseEntity.ok(ApiResponse.success("Produits récupérés", products));
    }

    @PatchMapping("/products/{id}/status")
    @Operation(summary = "Change le statut d'un produit", security = @SecurityRequirement(name = "bearerAuth"))
    public ResponseEntity<ApiResponse<AdminProductDto>> updateProductStatus(
            @PathVariable UUID id,
            @Valid @RequestBody UpdateProductStatusRequest request
    ) {
        AdminProductDto updated = productService.updateProductStatus(id, request.getStatus());
        return ResponseEntity.ok(ApiResponse.success("Statut produit mis à jour", updated));
    }
}