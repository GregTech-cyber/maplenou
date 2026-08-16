package softwareSolutions.maplenou.module.admin.dto;

import lombok.Builder;
import lombok.Getter;

import java.math.BigDecimal;
import java.util.Map;

@Getter
@Builder
public class DashboardStatsDto {

    private final long       totalUsers;
    private final long       totalShops;
    private final long       pendingShops;
    private final long       totalOrders;
    private final long       totalProducts;

    private final BigDecimal totalRevenue;
    private final BigDecimal revenueThisMonth;

    private final long       ordersThisMonth;
    private final long       newUsersThisMonth;
    private final Map<String, BigDecimal> monthlyRevenue;


    public DashboardStatsDto(
            long totalUsers, long totalShops, long pendingShops,
            long totalOrders, long totalProducts,
            BigDecimal totalRevenue, BigDecimal revenueThisMonth,
            long ordersThisMonth, long newUsersThisMonth,
            Map<String, BigDecimal> monthlyRevenue
    ) {
        this.totalUsers         = totalUsers;
        this.totalShops         = totalShops;
        this.pendingShops       = pendingShops;
        this.totalOrders        = totalOrders;
        this.totalProducts      = totalProducts;
        this.totalRevenue       = totalRevenue;
        this.revenueThisMonth   = revenueThisMonth;
        this.monthlyRevenue = monthlyRevenue;
        this.ordersThisMonth    = ordersThisMonth;
        this.newUsersThisMonth  = newUsersThisMonth;
    }
}


