import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { api } from '@/lib/api';
import { User, PageResponse, ApiResponse, UserStatus } from '@/types';

export function useUsers(page = 0, size = 20, role?: string) {
  return useQuery({
    queryKey: ['users', page, size, role],
    queryFn: async () => {
      const params = new URLSearchParams({ page: String(page), size: String(size) });
      if (role) params.set('role', role);
      const res = await api.get<ApiResponse<PageResponse<User>>>(`/api/admin/users?${params}`);
      return res.data.data;
    },
  });
}

export function useUpdateUserStatus() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ userId, status }: { userId: string; status: UserStatus }) =>
      api.patch<ApiResponse<User>>(`/api/admin/users/${userId}/status`, { status }),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['users'] }),
  });
}