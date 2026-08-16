import { useQueries }  from '@tanstack/react-query';
import { api }         from '@/lib/api';
import type {
    ApiResponse, PageResponse,
    Order, Shop, User, Product,
} from '@/types';

// Type partagé avec le dashboard

export type ActivityEventType =
    | 'order_placed'
    | 'order_cancelled'
    | 'order_confirmed'
    | 'shop_pending'
    | 'shop_approved'
    | 'user_signup'
    | 'product_added'
    | 'product_low_stock'
    | 'product_out_of_stock';

export interface ActivityItem {
    id:        string;
    type:      ActivityEventType;
    label:     string;
    sub:       string;
    timestamp: string;          // ISO — pour le tri
    timeAgo:   string;          // label formaté à afficher
}

// Formatage relatif

function timeAgo(iso: string): string {
    const diff = Date.now() - new Date(iso).getTime();
    const m    = Math.floor(diff / 60_000);
    if (m < 1)  return 'À l\'instant';
    if (m < 60) return `Il y a ${m} min`;
    const h = Math.floor(m / 60);
    if (h < 24) return `Il y a ${h}h`;
    const d = Math.floor(h / 24);
    return `Il y a ${d}j`;
}

// Normaliseurs

function fromOrders(orders: Order[]): ActivityItem[] {
    return orders.map(o => {
        const type: ActivityEventType =
            o.status === 'CANCELLED'  ? 'order_cancelled'  :
            o.status === 'CONFIRMED'  ? 'order_confirmed'  :
            'order_placed';

        const label =
            type === 'order_cancelled' ? 'Commande annulée'   :
            type === 'order_confirmed' ? 'Commande confirmée' :
            'Nouvelle commande';

        return {
            id:        `order-${o.id}`,
            type,
            label,
            sub:       `#${o.id.slice(0, 8).toUpperCase()} · ${o.buyerName}`,
            timestamp: o.createdAt,
            timeAgo:   timeAgo(o.createdAt),
        };
    });
}

function fromShops(shops: Shop[]): ActivityItem[] {
    return shops.map(s => {
        const type: ActivityEventType =
            s.status === 'APPROVED' ? 'shop_approved' : 'shop_pending';

        const label =
            type === 'shop_approved' ? 'Boutique approuvée' : 'Boutique soumise';

        return {
            id:        `shop-${s.id}`,
            type,
            label,
            sub:       s.name,
            timestamp: s.createdAt,
            timeAgo:   timeAgo(s.createdAt),
        };
    });
}

function fromUsers(users: User[]): ActivityItem[] {
    return users.map(u => ({
        id:        `user-${u.id}`,
        type:      'user_signup' as ActivityEventType,
        label:     'Nouvel utilisateur inscrit',
        sub:       u.email,
        timestamp: u.createdAt,
        timeAgo:   timeAgo(u.createdAt),
    }));
}

function fromProducts(products: Product[]): ActivityItem[] {
    return products.map(p => {
        const type: ActivityEventType =
            p.stockQuantity === 0   ? 'product_out_of_stock' :
            p.stockQuantity < 5     ? 'product_low_stock'    :
            'product_added';

        const label =
            type === 'product_out_of_stock' ? 'Produit en rupture de stock' :
            type === 'product_low_stock'    ? 'Stock faible'                :
            'Nouveau produit ajouté';

        return {
            id:        `product-${p.id}`,
            type,
            label,
            sub:       `${p.name} · ${p.shopName}`,
            timestamp: p.createdAt,
            timeAgo:   timeAgo(p.createdAt),
        };
    });
}

// Hook 

const LIMIT = 5; // items à afficher au total

export function useRecentActivity() {
    const results = useQueries({
        queries: [
            {
                queryKey: ['activity-orders'],
                queryFn:  async () => {
                    const res = await api.get<ApiResponse<PageResponse<Order>>>(
                        '/api/admin/orders',
                        { params: { page: 0, size: 10, sort: 'createdAt,desc' } },
                    );
                    return res.data.data.content;
                },
                staleTime: 30_000,
            },
            {
                queryKey: ['activity-shops'],
                queryFn:  async () => {
                    const res = await api.get<ApiResponse<PageResponse<Shop>>>(
                        '/api/shops/admin/all',
                        { params: { page: 0, size: 10, sort: 'createdAt,desc' } },
                    );
                    return res.data.data.content;
                },
                staleTime: 30_000,
            },
            {
                queryKey: ['activity-users'],
                queryFn:  async () => {
                    const res = await api.get<ApiResponse<PageResponse<User>>>(
                        '/api/admin/users',
                        { params: { page: 0, size: 10, sort: 'createdAt,desc' } },
                    );
                    return res.data.data.content;
                },
                staleTime: 30_000,
            },
            {
                queryKey: ['activity-products'],
                queryFn:  async () => {
                    const res = await api.get<ApiResponse<PageResponse<Product>>>(
                        '/api/admin/products',
                        { params: { page: 0, size: 10, sort: 'createdAt,desc' } },
                    );
                    return res.data.data.content;
                },
                staleTime: 30_000,
            },
        ],
    });

    const isLoading = results.some(r => r.isLoading);
    const isError   = results.every(r => r.isError);   // erreur totale seulement si tout échoue

    const items: ActivityItem[] = [
        ...fromOrders  (results[0].data ?? []),
        ...fromShops   (results[1].data ?? []),
        ...fromUsers   (results[2].data ?? []),
        ...fromProducts(results[3].data ?? []),
    ]
        .sort((a, b) => new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime())
        .slice(0, LIMIT);

    return { items, isLoading, isError };
}