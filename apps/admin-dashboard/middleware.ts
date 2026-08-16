import { NextResponse } from 'next/server'
import type { NextRequest } from 'next/server'

const PUBLIC_PATHS = ['/login']

export function middleware(request: NextRequest) {
  const { pathname } = request.nextUrl

  // Laisser passer les routes publiques
  if (PUBLIC_PATHS.some(p => pathname.startsWith(p))) {
    return NextResponse.next()
  }

  // Lire le store Zustand persisté dans le cookie ou localStorage
  // Next.js middleware tourne côté edge — on lit le cookie mkn-admin-auth
  const authCookie = request.cookies.get('mkn-admin-auth')?.value
  let isAuthenticated = false

  if (authCookie) {
    try {
      const parsed = JSON.parse(decodeURIComponent(authCookie))
      isAuthenticated = !!parsed?.state?.token
    } catch {
      isAuthenticated = false
    }
  }

  if (!isAuthenticated) {
    const loginUrl = new URL('/login', request.url)
    loginUrl.searchParams.set('redirect', pathname)
    return NextResponse.redirect(loginUrl)
  }

  return NextResponse.next()
}

export const config = {
  matcher: ['/((?!api|_next/static|_next/image|favicon.ico|.*\\.svg|.*\\.png|.*\\.ico|.*\\.webp|.*\\.woff2).*)'],
}


// .env.local — variables d'environnement Next.js
// NEXT_PUBLIC_API_URL=http://localhost:8080