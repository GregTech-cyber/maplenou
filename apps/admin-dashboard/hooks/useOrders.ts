import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api } from '@/lib/api';
import { Order, PageResponse, ApiResponse, OrderStatus } from '@/types';

export function useOrders(page = 0, size = 20, status?: OrderStatus) {
    return useQuery({
        queryKey: ['orders', page, size, status],
        queryFn: async () => {
            const params: Record<string, string> = {
                page: String(page),
                size: String(size),
            };
            if (status) params.status = status;

            const res = await api.get<ApiResponse<PageResponse<Order>>>(
                '/api/admin/orders',
                { params }
            );
            return res.data.data;
        },
    });
}

export function useUpdateOrderStatus() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ orderId, status }: { orderId: string; status: OrderStatus }) =>
      api.put<ApiResponse<Order>>(`/api/admin/orders/${orderId}/status`, { status }),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['orders'] }),
  });
}