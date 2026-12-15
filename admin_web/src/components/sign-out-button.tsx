'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { createClient } from '@/lib/supabase/client';
import { Button, type ButtonProps } from '@/components/ui/primitives';

export function SignOutButton({
  className,
  variant = 'ghost',
  size = 'sm',
  label = 'Sign out',
}: {
  className?: string;
  variant?: ButtonProps['variant'];
  size?: ButtonProps['size'];
  label?: string;
}) {
  const router = useRouter();
  const [loading, setLoading] = useState(false);

  return (
    <Button
      variant={variant}
      size={size}
      icon="logout"
      loading={loading}
      className={className}
      onClick={async () => {
        setLoading(true);
        try {
          await createClient().auth.signOut();
        } finally {
          router.replace('/login');
          router.refresh();
        }
      }}
    >
      {label}
    </Button>
  );
}
