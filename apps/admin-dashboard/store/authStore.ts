import { create } from 'zustand'
import { persist, StateStorage, createJSONStorage } from 'zustand/middleware'
import Cookies from 'js-cookie'

// 1. Définition  d'un stockage personnalisé basé sur les cookies pour Zustand
const cookieStorage: StateStorage = {
  getItem: (name) => {
    return Cookies.get(name) || null
  },
  setItem: (name, value) => {
    // Création d'un cookie valide pour tout le site (expire dans 7 jours par exemple)
    Cookies.set(name, value, { expires: 7, path: '/' })
  },
  removeItem: (name) => {
    Cookies.remove(name)
  },
}

interface AuthState {
  token: string | null
  user: any | null
  setLoginSuccess: (token: string, user: any) => void
  logout: () => void
}

export const useAuthStore = create<AuthState>()(
  persist(
    (set) => ({
      token: null,
      user: null,
      setLoginSuccess: (token, user) => set({ token, user }),
      logout: () => set({ token: null, user: null }),
    }),
    {
      name: 'mkn-admin-auth',
      storage: createJSONStorage(() => cookieStorage)
    }
  )
)