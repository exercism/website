import { useState, useEffect } from 'react'
import { useThemeObserver } from '@/hooks/use-theme-observer'
import { bodyHasClassName } from '@/utils'

export function useStripeFormTheme(): 'light' | 'dark' | 'matrix' {
  const [theme, setTheme] = useState<'light' | 'dark' | 'matrix'>('light')
  const { explicitTheme } = useThemeObserver()

  const alwaysDark = bodyHasClassName('controller-insiders')

  useEffect(() => {
    if (
      (explicitTheme === 'theme-light' || explicitTheme === 'theme-sepia') &&
      !alwaysDark
    ) {
      setTheme('light')
    } else if (explicitTheme === 'theme-matrix' && !alwaysDark) {
      setTheme('matrix')
    } else setTheme('dark')
  }, [alwaysDark, explicitTheme])

  return theme
}
