import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { api } from '@/lib/api';
import { Shop, PageResponse, ApiResponse, ShopStatus } from '@/types';

export function useShops(page = 0, size = 20, status?: ShopStatus) {
  return useQuery({
    queryKey: ['shops', page, size, status],
    queryFn: async () => {
      const params = new URLSearchParams({ page: String(page), size: String(size) });
      const endpoint = status === undefined
        ? `/api/shops/admin/all?${params}`
        : `/api/shops?${params}&status=${status}`;
      const res = await api.get<ApiResponse<PageResponse<Shop>>>(endpoint);
      return res.data.data;
    },
  });
}

export function useUpdateShopStatus() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ shopId, status }: { shopId: string; status: ShopStatus }) =>
      api.patch<ApiResponse<Shop>>(`/api/shops/admin/${shopId}/status`, { status }),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['shops'] }),
  });
}