// app/(seller)/layout.tsx
'use client'

import { usePathname } from 'next/navigation'
import Link from 'next/link'
import { useLogout } from '@/hooks/useAuth'
import { useAuthStore } from '@/store/authStore'
import { cn, getInitials } from '@/lib/utils'
import {
    LayoutDashboard,
    ShoppingCart,
    Package,
    User,
    LogOut,
} from 'lucide-react'
import type { ReactNode } from 'react'

const NAV_ITEMS = [
    { href: '/seller',          icon: LayoutDashboard, label: 'Dashboard'  },
    { href: '/seller/orders',   icon: ShoppingCart,    label: 'Commandes'  },
    { href: '/seller/products', icon: Package,         label: 'Produits'   },
    { href: '/seller/profile',  icon: User,            label: 'Profil'     },
]

export default function SellerLayout({ children }: { children: ReactNode }) {
    const pathname = usePathname()
    const logout   = useLogout()
    const { user } = useAuthStore()

    return (
        <div className="flex flex-col min-h-screen bg-[#080a0f] max-w-lg mx-auto">

            {/* Header */}
            <header className="sticky top-0 z-40 flex items-center justify-between
                               px-4 py-3 bg-[#0d1117] border-b border-white/[0.06]">
                <div className="flex items-center gap-2.5">
                    <div className="w-7 h-7 bg-amber-500 rounded-lg flex items-center justify-center">
                        <span className="text-black font-bold text-xs">MK</span>
                    </div>
                    <div>
                        <p className="text-white text-xs font-semibold leading-none">Ma Kplé nou</p>
                        <p className="text-slate-500 text-[10px] mt-0.5">Espace vendeur</p>
                    </div>
                </div>

                <div className="flex items-center gap-2">
                    <div className="w-7 h-7 rounded-full bg-amber-500/15
                                    flex items-center justify-center">
                        <span className="text-amber-400 text-xs font-semibold">
                            {user?.name ? getInitials(user.name) : 'VD'}
                        </span>
                    </div>
                    <button
                        onClick={logout}
                        className="p-1.5 rounded-lg text-slate-500 hover:text-red-400
                                   hover:bg-red-500/10 transition-colors"
                        title="Déconnexion"
                    >
                        <LogOut size={15} />
                    </button>
                </div>
            </header>

            {/* Contenu */}
            <main className="flex-1 overflow-y-auto pb-24">
                {children}
            </main>

            {/* Bottom nav */}
            <nav className="fixed bottom-0 left-1/2 -translate-x-1/2 w-full max-w-lg z-40
                            bg-[#0d1117] border-t border-white/[0.06]
                            flex items-stretch">
                {NAV_ITEMS.map(({ href, icon: Icon, label }) => {
                    const active = href === '/seller'
                        ? pathname === '/seller'
                        : pathname.startsWith(href)

                    return (
                        <Link
                            key={href}
                            href={href}
                            className={cn(
                                'flex-1 flex flex-col items-center justify-center gap-1 py-3',
                                'text-[10px] font-medium transition-colors',
                                active
                                    ? 'text-amber-400'
                                    : 'text-slate-500 hover:text-slate-300'
                            )}
                        >
                            <div className={cn(
                                'flex items-center justify-center w-8 h-6 rounded-full transition-colors',
                                active && 'bg-amber-500/10'
                            )}>
                                <Icon size={17} />
                            </div>
                            {label}
                        </Link>
                    )
                })}
            </nav>
        </div>
    )
}