'use client'

import { useQuery }      from '@tanstack/react-query'
import {
    AreaChart, Area, XAxis, YAxis, Tooltip, ResponsiveContainer
} from 'recharts'
import {
    Users, Store, ShoppingCart, TrendingUp, Clock,
    ArrowUpRight, AlertCircle, CheckCircle, XCircle, Package, PackageX,
} from 'lucide-react'
import { api }                          from '@/lib/api'
import { formatCurrency }               from '@/lib/utils'
import { useThemeStore }                from '@/store/themeStore'
import { useRecentActivity }            from '@/hooks/useRecentActivity'
import type { ActivityItem, ActivityEventType } from '@/hooks/useRecentActivity'
import type { ApiResponse, DashboardStats }     from '@/types'

// Types

type MonthlyRevenue = Record<string, number>

type DashboardFull = Omit<DashboardStats, 'monthlyRevenue'> & {
    monthlyRevenue:    MonthlyRevenue
    ordersGrowth?:     number
    revenueGrowth?:    number
}

// KPI Card

function StatCard({
    label, value, sub, icon: Icon, accent = false,
}: {
    label:   string
    value:   string | number
    sub?:    React.ReactNode
    icon:    React.ElementType
    accent?: boolean
}) {
    if (accent) {
        return (
            <div
                className="rounded-2xl p-5 flex flex-col gap-3 relative overflow-hidden"
                style={{ background: '#f59e0b' }}
            >
                <div
                    className="absolute inset-0 pointer-events-none"
                    style={{
                        backgroundImage: 'radial-gradient(circle, rgba(255,255,255,0.14) 1px, transparent 1px)',
                        backgroundSize:  '18px 18px',
                    }}
                />
                <div className="relative flex items-center justify-between">
                    <span className="text-xs font-medium tracking-wide uppercase" style={{ color: '#78350f' }}>
                        {label}
                    </span>
                    <div className="p-1.5 rounded-xl" style={{ background: 'rgba(255,255,255,0.25)' }}>
                        <Icon size={14} style={{ color: '#451a03' }} />
                    </div>
                </div>
                <div className="relative">
                    <p className="text-2xl font-semibold tracking-tight" style={{ color: '#ffffff' }}>
                        {value}
                    </p>
                    {sub && <p className="text-xs mt-1" style={{ color: '#fde68a' }}>{sub}</p>}
                </div>
            </div>
        )
    }

    return (
        <div
            className="rounded-2xl p-5 flex flex-col gap-3"
            style={{ background: 'var(--card-bg)', border: '0.5px solid var(--card-border)' }}
        >
            <div className="flex items-center justify-between">
                <span className="text-xs font-medium tracking-wide uppercase" style={{ color: 'var(--card-sub)' }}>
                    {label}
                </span>
                <div className="p-1.5 rounded-xl" style={{ background: 'var(--icon-bg)' }}>
                    <Icon size={14} style={{ color: 'var(--card-sub)' }} />
                </div>
            </div>
            <div>
                <p className="text-2xl font-semibold tracking-tight" style={{ color: 'var(--card-text)' }}>
                    {value}
                </p>
                {sub && <div className="mt-1">{sub}</div>}
            </div>
        </div>
    )
}

// Growth Badge

function GrowthBadge({ value, suffix = '' }: { value?: number; suffix?: string }) {
    if (value == null) return null
    const pos = value >= 0
    return (
        <span className="text-xs" style={{ color: pos ? '#059669' : '#dc2626' }}>
            {pos ? '+' : ''}{value}{suffix}
        </span>
    )
}

// Pending Badge

function PendingBadge({ total }: { total: number }) {
    return (
        <span
            className="inline-flex items-center gap-1 text-xs font-medium px-2 py-0.5 rounded"
            style={{ background: 'rgba(245,158,11,0.12)', color: '#b45309' }}
        >
            <AlertCircle size={10} />
            sur {total} boutiques
        </span>
    )
}

// Activity Feed

const ACTIVITY_COLORS: Record<ActivityEventType, string> = {
    order_placed:          '#6366f1',
    order_confirmed:       '#10b981',
    order_cancelled:       '#ef4444',
    shop_pending:          '#f59e0b',
    shop_approved:         '#10b981',
    user_signup:           '#6366f1',
    product_added:         '#0d9488',
    product_low_stock:     '#f97316',
    product_out_of_stock:  '#ef4444',
}

const ACTIVITY_ICONS: Record<ActivityEventType, React.ElementType> = {
    order_placed:          ShoppingCart,
    order_confirmed:       CheckCircle,
    order_cancelled:       XCircle,
    shop_pending:          Store,
    shop_approved:         Package,
    user_signup:           Users,
    product_added:         Package,
    product_low_stock:     PackageX,
    product_out_of_stock:  PackageX,
}

function ActivityFeedSkeleton() {
    return (
        <div className="flex flex-col gap-3">
            {Array.from({ length: 5 }).map((_, i) => (
                <div key={i} className="flex items-center gap-3 py-1">
                    <div className="w-7 h-7 rounded-lg animate-pulse flex-shrink-0"
                         style={{ background: 'var(--icon-bg)' }} />
                    <div className="flex-1 space-y-1.5">
                        <div className="h-3 w-3/4 rounded animate-pulse" style={{ background: 'var(--icon-bg)' }} />
                        <div className="h-2.5 w-1/2 rounded animate-pulse" style={{ background: 'var(--icon-bg)' }} />
                    </div>
                    <div className="h-2.5 w-12 rounded animate-pulse" style={{ background: 'var(--icon-bg)' }} />
                </div>
            ))}
        </div>
    )
}

function ActivityFeed({ items, isLoading }: { items: ActivityItem[]; isLoading: boolean }) {
    if (isLoading) return <ActivityFeedSkeleton />

    if (!items.length) {
        return (
            <p className="text-xs text-center py-8" style={{ color: 'var(--text-muted)' }}>
                Aucune activité récente
            </p>
        )
    }

    return (
        <div className="flex flex-col">
            {items.map((item, i) => {
                const Icon  = ACTIVITY_ICONS[item.type]
                const color = ACTIVITY_COLORS[item.type]
                return (
                    <div
                        key={item.id}
                        className="flex items-center gap-3 py-2.5"
                        style={{
                            borderBottom: i < items.length - 1
                                ? '0.5px solid var(--border)'
                                : 'none',
                        }}
                    >
                        <div
                            className="w-7 h-7 rounded-lg flex items-center justify-center flex-shrink-0"
                            style={{ background: `${color}18` }}
                        >
                            <Icon size={13} style={{ color }} />
                        </div>
                        <div className="flex-1 min-w-0">
                            <p className="text-xs font-medium truncate" style={{ color: 'var(--text-primary)' }}>
                                {item.label}
                            </p>
                            <p className="text-xs truncate" style={{ color: 'var(--text-muted)' }}>
                                {item.sub}
                            </p>
                        </div>
                        <span className="text-xs flex-shrink-0" style={{ color: 'var(--text-muted)' }}>
                            {item.timeAgo}
                        </span>
                    </div>
                )
            })}
        </div>
    )
}

// Skeleton page

function Skeleton({ className }: { className?: string }) {
    return (
        <div className={`rounded-lg animate-pulse ${className}`}
             style={{ background: 'var(--icon-bg)' }} />
    )
}

function DashboardSkeleton() {
    return (
        <div className="space-y-6 max-w-6xl">
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
                {Array.from({ length: 4 }).map((_, i) => <Skeleton key={i} className="h-28" />)}
            </div>
            <div className="grid grid-cols-1 lg:grid-cols-[2fr_1fr] gap-4">
                <Skeleton className="h-72" />
                <Skeleton className="h-72" />
            </div>
        </div>
    )
}

// Page

export default function DashboardPage() {
    const { theme } = useThemeStore()

    const { data: stats, isLoading: statsLoading } = useQuery({
        queryKey: ['dashboard-stats'],
        queryFn:  async () => {
            const { data } = await api.get<ApiResponse<DashboardFull>>('/api/admin/stats')
            return data.data
        },
    })

    const { items: activityItems, isLoading: activityLoading } = useRecentActivity()

    const revenueData: { month: string; revenue: number }[] =
        stats?.monthlyRevenue && typeof stats.monthlyRevenue === 'object'
            ? Object.entries(stats.monthlyRevenue).map(([month, revenue]) => ({
                month,
                revenue: Number(revenue),
            }))
            : []

    const revenueGrowthPct: number | undefined = (() => {
        if (stats?.revenueGrowth != null) return stats.revenueGrowth
        if (revenueData.length >= 2) {
            const prev = revenueData[revenueData.length - 2].revenue
            const curr = revenueData[revenueData.length - 1].revenue
            if (prev > 0) return Math.round(((curr - prev) / prev) * 100)
        }
        return undefined
    })()

    if (statsLoading) return <DashboardSkeleton />

    const isDark       = theme === 'dark'
    const tooltipBg    = isDark ? '#111827' : '#ffffff'
    const tooltipColor = isDark ? '#f1f5f9' : '#111827'
    const axisColor    = isDark ? '#64748b' : '#9ca3af'
    const gridColor    = isDark ? 'rgba(255,255,255,0.04)' : 'rgba(0,0,0,0.05)'

    return (
        <div className="space-y-6 max-w-6xl">

            <p className="text-xs font-medium tracking-widest uppercase" style={{ color: 'var(--text-muted)' }}>
                Vue d'ensemble
            </p>

            {/* KPI cards */}
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
                <StatCard
                    label="Revenu total"
                    value={formatCurrency(stats?.totalRevenue ?? 0)}
                    sub={`${formatCurrency(stats?.revenueThisMonth ?? 0)} ce mois`}
                    icon={TrendingUp}
                    accent
                />
                <StatCard
                    label="Commandes"
                    value={stats?.totalOrders ?? 0}
                    sub={
                        stats?.ordersThisMonth != null
                            ? <GrowthBadge value={stats.ordersThisMonth} suffix=" ce mois" />
                            : undefined
                    }
                    icon={ShoppingCart}
                />
                <StatCard
                    label="Utilisateurs"
                    value={stats?.totalUsers ?? 0}
                    sub={
                        stats?.newUsersThisMonth != null
                            ? <span className="text-xs" style={{ color: 'var(--card-sub)' }}>
                                +{stats.newUsersThisMonth} nouveaux
                              </span>
                            : undefined
                    }
                    icon={Users}
                />
                <StatCard
                    label="Boutiques en attente"
                    value={stats?.pendingShops ?? 0}
                    sub={<PendingBadge total={stats?.totalShops ?? 0} />}
                    icon={Clock}
                />
            </div>

            {/* Chart + Activity */}
            <div className="grid grid-cols-1 lg:grid-cols-[2fr_1fr] gap-4">

                {/* Revenue chart */}
                <div
                    className="rounded-2xl p-6"
                    style={{ background: 'var(--card-bg)', border: '0.5px solid var(--card-border)' }}
                >
                    <div className="flex items-start justify-between mb-6">
                        <div>
                            <h2 className="text-sm font-medium" style={{ color: 'var(--card-text)' }}>
                                Évolution du revenu
                            </h2>
                            <p className="text-xs mt-0.5" style={{ color: 'var(--card-sub)' }}>
                                {revenueData.length > 0 ? `${revenueData.length} derniers mois` : '6 derniers mois'}
                            </p>
                        </div>
                        {revenueGrowthPct != null && (
                            <div
                                className="flex items-center gap-1 text-xs font-medium px-2.5 py-1 rounded-full"
                                style={{
                                    background: revenueGrowthPct >= 0 ? 'rgba(16,185,129,0.10)' : 'rgba(239,68,68,0.10)',
                                    color:      revenueGrowthPct >= 0 ? '#059669' : '#dc2626',
                                }}
                            >
                                <ArrowUpRight
                                    size={12}
                                    style={{ transform: revenueGrowthPct < 0 ? 'rotate(90deg)' : undefined }}
                                />
                                {revenueGrowthPct >= 0 ? '+' : ''}{revenueGrowthPct}%
                            </div>
                        )}
                    </div>

                    <ResponsiveContainer width="100%" height={180}>
                        <AreaChart data={revenueData} margin={{ top: 4, right: 0, left: 0, bottom: 0 }}>
                            <defs>
                                <linearGradient id="revenueGrad" x1="0" y1="0" x2="0" y2="1">
                                    <stop offset="0%"   stopColor="#f59e0b" stopOpacity={0.18} />
                                    <stop offset="100%" stopColor="#f59e0b" stopOpacity={0} />
                                </linearGradient>
                            </defs>
                            <XAxis
                                dataKey="month"
                                tick={{ fontSize: 11, fill: axisColor }}
                                axisLine={false} tickLine={false}
                            />
                            <YAxis
                                tickFormatter={v => `${(v / 1000).toFixed(0)}k`}
                                tick={{ fontSize: 11, fill: axisColor }}
                                axisLine={false} tickLine={false}
                                width={36}
                            />
                            <Tooltip
                                formatter={(value: number) => [formatCurrency(value), 'Revenu']}
                                contentStyle={{
                                    background:   tooltipBg,
                                    border:       '0.5px solid var(--border)',
                                    borderRadius: 10,
                                    fontSize:     12,
                                    color:        tooltipColor,
                                }}
                                cursor={{ stroke: gridColor, strokeWidth: 1 }}
                            />
                            <Area
                                type="monotone"
                                dataKey="revenue"
                                stroke="#f59e0b"
                                strokeWidth={2}
                                fill="url(#revenueGrad)"
                                dot={false}
                                activeDot={{ r: 4, fill: '#f59e0b', strokeWidth: 0 }}
                            />
                        </AreaChart>
                    </ResponsiveContainer>
                </div>

                {/* Activity feed */}
                <div
                    className="rounded-2xl p-5"
                    style={{ background: 'var(--card-bg)', border: '0.5px solid var(--card-border)' }}
                >
                    <div className="mb-4">
                        <h2 className="text-sm font-medium" style={{ color: 'var(--card-text)' }}>
                            Activité récente
                        </h2>
                        <p className="text-xs mt-0.5" style={{ color: 'var(--card-sub)' }}>
                            Aujourd'hui
                        </p>
                    </div>
                    <ActivityFeed items={activityItems} isLoading={activityLoading} />
                </div>

            </div>
        </div>
    )
}