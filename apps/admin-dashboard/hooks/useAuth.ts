import { useMutation } from '@tanstack/react-query';
import { useRouter }   from 'next/navigation';
import { toast }       from 'sonner';
import { api }         from '@/lib/api';
import { useAuthStore } from '@/store/authStore';
import type { ApiResponse, AuthResponse, LoginRequest } from '@/types';

export function useLogin() {
  const { setLoginSuccess } = useAuthStore(); // ← était setAuth
  const router = useRouter();

  return useMutation({
    mutationFn: async (credentials: LoginRequest) => {
      const { data } = await api.post<ApiResponse<AuthResponse>>(
        '/api/auth/login',
        credentials
      );
      return data.data;
    },

    onSuccess: (data) => {
      if (data.role !== 'ADMIN') {
        toast.error('Accès refusé — ce panel est réservé aux administrateurs.');
        return;
      }
      setLoginSuccess(data.token, {
        userId: data.userId,
        name:   data.name,
        email:  data.email,
        role:   data.role,
      });
      toast.success(`Bienvenue, ${data.name} !`);
      router.push('/');
    },

    onError: (error: any) => {
      const message = error.response?.data?.message ?? 'Identifiants incorrects';
      toast.error(message);
      return;
    },
  });
}

export function useLogout() {
  const { logout } = useAuthStore();
  const router     = useRouter();

  return () => {
    logout();
    router.push('/login');
    toast.success('Déconnexion réussie');
  };
}