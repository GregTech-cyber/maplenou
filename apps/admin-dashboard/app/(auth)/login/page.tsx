'use client'

import { useForm } from 'react-hook-form'
import { zodResolver } from '@hookform/resolvers/zod'
import { z } from 'zod'
import { Sun, Moon } from 'lucide-react'
import { useLogin } from '@/hooks/useAuth'
import { useThemeStore } from '@/store/themeStore'
import type { LoginRequest } from '@/types'

const schema = z.object({
    email: z.string().email('Email invalide'),
    password: z.string().min(1, 'Mot de passe requis'),
})

export default function LoginPage() {
    const { mutate: login, isPending } = useLogin()
    const { theme, toggleTheme } = useThemeStore()

    const { register, handleSubmit, formState: { errors } } = useForm<LoginRequest>({
        resolver: zodResolver(schema),
    })

    return (
        <div
            className="min-h-screen flex items-center justify-center p-4 transition-colors duration-200"
            style={{ background: 'var(--bg-base)' }}
        >
            {/* Grille décorative */}
            <div
                className="absolute inset-0 pointer-events-none"
                style={{
                    backgroundImage: [
                        'linear-gradient(rgba(234,179,8,0.03) 1px, transparent 1px)',
                        'linear-gradient(90deg, rgba(234,179,8,0.03) 1px, transparent 1px)',
                    ].join(','),
                    backgroundSize: '64px 64px',
                }}
            />

            {/* Toggle thème — coin supérieur droit */}
            <button
                onClick={toggleTheme}
                className="absolute top-4 right-4 p-2 rounded-lg transition-colors"
                style={{
                    color: 'var(--text-muted)',
                    background: 'transparent',
                }}
                onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
                onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}
                title={theme === 'dark' ? 'Passer en mode clair' : 'Passer en mode sombre'}
            >
                {theme === 'dark' ? <Sun size={16} /> : <Moon size={16} />}
            </button>

            <div className="relative w-full max-w-sm">

                {/* Logo / titre */}
                <div className="mb-10 text-center">
                    <div className="inline-flex items-center justify-center w-14 h-14 rounded-2xl mb-4">
                        <img
                            src="/logo-test.svg"
                            alt="Maplenou"
                            className="w-14 h-14 rounded-2xl object-cover"
                        />
                    </div>
                    <h1
                        className="text-2xl font-semibold tracking-tight"
                        style={{ color: 'var(--text-primary)' }}
                    >
                        Maplenou
                    </h1>
                    <p className="text-sm mt-1" style={{ color: 'var(--text-muted)' }}>
                        Panel d'administration
                    </p>
                </div>

                {/* Formulaire */}
                <form onSubmit={handleSubmit(data => login(data))} className="space-y-4">

                    <div>
                        <label
                            className="block text-sm mb-1.5"
                            htmlFor="email"
                            style={{ color: 'var(--text-secondary)' }}
                        >
                            Adresse e-mail
                        </label>
                        <input
                            id="email"
                            type="email"
                            autoComplete="email"
                            placeholder="admin@maplenou.com"
                            {...register('email')}
                            className="w-full rounded-xl px-4 py-3 text-sm transition-colors
                                       focus:outline-none focus:ring-1 focus:ring-amber-500"
                            style={{
                                background: 'var(--bg-surface)',
                                border: '1px solid var(--border)',
                                color: 'var(--text-primary)',
                            }}
                            onFocus={e => (e.currentTarget.style.borderColor = '#f59e0b')}
                            onBlur={e => (e.currentTarget.style.borderColor = 'var(--border)')}
                        />
                        {errors.email && (
                            <p className="text-red-400 text-xs mt-1">{errors.email.message}</p>
                        )}
                    </div>

                    <div>
                        <label
                            className="block text-sm mb-1.5"
                            htmlFor="password"
                            style={{ color: 'var(--text-secondary)' }}
                        >
                            Mot de passe
                        </label>
                        <input
                            id="password"
                            type="password"
                            autoComplete="current-password"
                            placeholder="••••••••"
                            {...register('password')}
                            className="w-full rounded-xl px-4 py-3 text-sm transition-colors
                                       focus:outline-none focus:ring-1 focus:ring-amber-500"
                            style={{
                                background: 'var(--bg-surface)',
                                border: '1px solid var(--border)',
                                color: 'var(--text-primary)',
                            }}
                            onFocus={e => (e.currentTarget.style.borderColor = '#f59e0b')}
                            onBlur={e => (e.currentTarget.style.borderColor = 'var(--border)')}
                        />
                        {errors.password && (
                            <p className="text-red-400 text-xs mt-1">{errors.password.message}</p>
                        )}
                    </div>

                    <button
                        type="submit"
                        disabled={isPending}
                        className="w-full bg-amber-500 hover:bg-amber-400 disabled:opacity-50
                                   disabled:cursor-not-allowed text-stone-950 font-semibold
                                   rounded-xl py-3 text-sm transition-colors mt-2"
                    >
                        {isPending ? 'Connexion…' : 'Se connecter'}
                    </button>
                </form>

                <p className="text-center text-xs mt-8" style={{ color: 'var(--text-muted)' }}>
                    Accès réservé aux administrateurs
                </p>
            </div>
        </div>
    )
}