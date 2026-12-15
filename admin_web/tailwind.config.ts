import type { Config } from 'tailwindcss';

const config: Config = {
  content: ['./src/**/*.{ts,tsx,mdx}'],
  theme: {
    extend: {
      colors: {
        obsidian: {
          DEFAULT: '#09090B',
          950: '#09090B',
          900: '#0E0E11',
          850: '#121215',
          800: '#17171B',
          700: '#1E1E24',
          600: '#27272A',
          500: '#3F3F46',
          muted: '#A1A1AA',
          soft: '#D4D4D8',
        },
        gold: {
          DEFAULT: '#FACC15',
          200: '#FEF08A',
          300: '#FDE047',
          400: '#FACC15',
          500: '#EAB308',
          600: '#CA8A04',
          tint: '#2A2100',
        },
        signal: {
          green: '#22C55E',
          'green-soft': '#0F291A',
          red: '#EF4444',
          'red-soft': '#2D1114',
          amber: '#F59E0B',
          'amber-soft': '#2B2105',
          blue: '#38BDF8',
          'blue-soft': '#0C2233',
          violet: '#A78BFA',
          'violet-soft': '#1E1633',
        },
      },
      fontFamily: {
        sans: [
          'var(--font-plus-jakarta)',
          'ui-sans-serif',
          'system-ui',
          '-apple-system',
          'Segoe UI',
          'Roboto',
          'sans-serif',
        ],
        mono: [
          'var(--font-jetbrains-mono)',
          'ui-monospace',
          'SFMono-Regular',
          'Menlo',
          'monospace',
        ],
      },
      boxShadow: {
        gold: '0 0 0 1px rgba(250, 204, 21, 0.25), 0 8px 30px -12px rgba(250, 204, 21, 0.35)',
        panel: '0 1px 0 0 rgba(255, 255, 255, 0.03) inset, 0 20px 40px -24px rgba(0, 0, 0, 0.8)',
      },
      keyframes: {
        'pulse-ring': {
          '0%': { transform: 'scale(0.6)', opacity: '0.7' },
          '100%': { transform: 'scale(2.2)', opacity: '0' },
        },
        'fade-up': {
          '0%': { opacity: '0', transform: 'translateY(6px)' },
          '100%': { opacity: '1', transform: 'translateY(0)' },
        },
        shimmer: {
          '100%': { transform: 'translateX(100%)' },
        },
      },
      animation: {
        'pulse-ring': 'pulse-ring 1.8s cubic-bezier(0.2, 0.6, 0.3, 1) infinite',
        'fade-up': 'fade-up 0.28s ease-out both',
        shimmer: 'shimmer 1.6s infinite',
      },
    },
  },
  plugins: [],
};

export default config;
