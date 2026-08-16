'use client';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { Toaster } from 'sonner';
import { useState } from 'react';
import { ThemeProvider } from '@/components/ThemeProvider';
import { useThemeStore } from '@/store/themeStore';

function ToasterWrapper() {
  const { theme } = useThemeStore();
  return (
    <Toaster
      position="top-right"
      theme={theme}
      toastOptions={{
        style:
          theme === 'dark'
            ? { background: '#0f1117', border: '1px solid rgba(255,255,255,0.08)', color: '#e2e8f0' }
            : { background: '#ffffff', border: '1px solid rgba(0,0,0,0.10)', color: '#111827' },
      }}
    />
  );
}

export function Providers({ children }: { children: React.ReactNode }) {
  const [queryClient] = useState(() => new QueryClient({
    defaultOptions: {
      queries: {
        staleTime:            60 * 1000,
        retry:                1,
        refetchOnWindowFocus: false,
      },
    },
  }));

  return (
    <QueryClientProvider client={queryClient}>
      <ThemeProvider>
        {children}
        <ToasterWrapper />
      </ThemeProvider>
    </QueryClientProvider>
  );
}
