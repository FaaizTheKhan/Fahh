import Link from 'next/link';
import { BrandMark, Wordmark } from '@/components/brand';

export default function NotFound() {
  return (
    <div className="flex min-h-screen items-center justify-center px-4">
      <div className="panel w-full max-w-md p-8 text-center">
        <div className="flex justify-center">
          <BrandMark size={40} />
        </div>
        <p className="mt-5 font-mono text-[10px] uppercase tracking-[0.24em] text-gold">
          404 · Sector not found
        </p>
        <h1 className="mt-2 text-xl font-bold text-obsidian-soft">
          This console route does not exist
        </h1>
        <p className="mt-2 text-xs leading-relaxed text-obsidian-muted">
          Check the URL or return to the dispatch radar to continue operations.
        </p>
        <Link href="/dispatch" className="btn-primary mt-6 w-full">
          Return to dispatch
        </Link>
        <div className="mt-6 flex justify-center">
          <Wordmark />
        </div>
      </div>
    </div>
  );
}
