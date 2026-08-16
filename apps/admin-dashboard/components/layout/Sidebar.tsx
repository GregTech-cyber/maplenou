'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useLogout } from '@/hooks/useAuth';
import { useAuthStore } from '@/store/authStore';
import { cn, getInitials } from '@/lib/utils';
import {
  LayoutDashboard, Users, Store, Package,
  ShoppingCart, CreditCard, Bell, FileText,
  LogOut, Tag,
} from 'lucide-react';

const navItems = [
  { href: '/', icon: LayoutDashboard, label: 'Dashboard' },
  { href: '/users', icon: Users, label: 'Utilisateurs' },
  { href: '/shops', icon: Store, label: 'Boutiques' },
  { href: '/categories', icon: Tag, label: 'Catégories' },
  { href: '/products', icon: Package, label: 'Produits' },
  { href: '/orders', icon: ShoppingCart, label: 'Commandes' },
  { href: '/transactions', icon: CreditCard, label: 'Transactions' },
  { href: '/notifications', icon: Bell, label: 'Notifications' },
  { href: '/audit-logs', icon: FileText, label: 'Journaux' },
];

export default function Sidebar() {
  const pathname = usePathname();
  const logout = useLogout();
  const { user } = useAuthStore();

  return (
    <aside
      className="w-60 shrink-0 h-screen flex flex-col border-r"
      style={{
        background: 'var(--bg-surface)',
        borderColor: 'var(--border)',
      }}
    >
      {/* Logo */}
      <div className="px-5 py-6 border-b" style={{ borderColor: 'var(--border)' }}>
        <div className="flex items-center gap-3">
          <div className="w-8 h-8 bg-amber-500 rounded-lg flex items-center justify-center shrink-0">
            <img
              src="/logo-test.svg"
              alt="Maplenou"
              className="w-8 h-8 rounded-2xl object-cover"
            />
          </div>
          <div>
            <p className="text-sm font-semibold leading-none" style={{ color: 'var(--text-primary)' }}>Maplenou</p>
            <p className="text-xs mt-0.5" style={{ color: 'var(--text-muted)' }}>Administration</p>
          </div>
        </div>
      </div>

      {/* Navigation */}
      <nav className="flex-1 px-3 py-4 space-y-0.5 overflow-y-auto">
        {navItems.map(({ href, icon: Icon, label }) => {
          const active = pathname === href || (href !== '/' && pathname.startsWith(href));
          return (
            <Link
              key={href}
              href={href}
              className={cn(
                'flex items-center gap-3 px-3 py-2.5 rounded-lg text-sm transition-colors',
              )}
              style={{
                background: active ? 'var(--bg-active)' : 'transparent',
                color: active ? '#f59e0b' : 'var(--text-secondary)',
                fontWeight: active ? 500 : 400,
              }}
              onMouseEnter={e => {
                if (!active) (e.currentTarget as HTMLElement).style.background = 'var(--bg-hover)';
              }}
              onMouseLeave={e => {
                if (!active) (e.currentTarget as HTMLElement).style.background = 'transparent';
              }}
            >
              <Icon size={16} className="shrink-0" />
              {label}
            </Link>
          );
        })}
      </nav>

      {/* Profil + déconnexion */}
      <div className="px-3 py-4 border-t" style={{ borderColor: 'var(--border)' }}>
        <div className="flex items-center gap-3 px-3 py-2 mb-1">
          <div className="w-7 h-7 rounded-full bg-amber-500/15 flex items-center justify-center shrink-0">
            <span className="text-amber-500 text-xs font-semibold">
              {user?.name ? getInitials(user.name) : 'AD'}
            </span>
          </div>
          <div className="flex-1 min-w-0">
            <p className="text-xs font-medium truncate" style={{ color: 'var(--text-primary)' }}>{user?.name}</p>
            <p className="text-xs truncate" style={{ color: 'var(--text-muted)' }}>{user?.email}</p>
          </div>
        </div>
        <button
          onClick={logout}
          className="flex items-center gap-3 w-full px-3 py-2.5 rounded-lg text-sm transition-colors hover:bg-red-500/10 hover:text-red-500"
          style={{ color: 'var(--text-secondary)' }}
        >
          <LogOut size={16} className="shrink-0" />
          Déconnexion
        </button>
      </div>
    </aside>
  );
}
