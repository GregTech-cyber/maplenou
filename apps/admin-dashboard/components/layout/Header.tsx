'use client';

import { Bell, Sun, Moon } from 'lucide-react';
import { usePathname }     from 'next/navigation';
import Link                from 'next/link';
import { useThemeStore }   from '@/store/themeStore';

const PAGE_TITLES: Record<string, string> = {
  '/':              'Dashboard',
  '/users':         'Utilisateurs',
  '/shops':         'Boutiques',
  '/categories':    'Catégories',
  '/products':      'Produits',
  '/orders':        'Commandes',
  '/transactions':  'Transactions',
  '/notifications': 'Notifications',
  '/audit-logs':    'Journaux d\'audit',
};

export function Header() {
  const pathname            = usePathname();
  const title               = PAGE_TITLES[pathname] ?? 'Administration';
  const { theme, toggleTheme } = useThemeStore();

  return (
    <header
      className="h-14 shrink-0 border-b flex items-center justify-between px-6"
      style={{
        background:  'var(--bg-surface)',
        borderColor: 'var(--border)',
      }}
    >
      <h1 className="font-semibold text-sm" style={{ color: 'var(--text-primary)' }}>
        {title}
      </h1>

      <div className="flex items-center gap-1">
        {/* Toggle thème */}
        <button
          onClick={toggleTheme}
          className="p-2 rounded-lg transition-colors"
          style={{ color: 'var(--text-secondary)' }}
          onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
          onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}
          title={theme === 'dark' ? 'Passer en mode clair' : 'Passer en mode sombre'}
        >
          {theme === 'dark'
            ? <Moon  size={16} />
            : <Sun size={16} />
          }
        </button>

        {/* Notifications */}
        <Link
          href="/notifications"
          className="relative p-2 rounded-lg transition-colors"
          style={{ color: 'var(--text-secondary)' }}
          onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
          onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}
        >
          <Bell size={16} />
          <span className="absolute top-1.5 right-1.5 w-1.5 h-1.5 bg-amber-500 rounded-full" />
        </Link>
      </div>
    </header>
  );
}
