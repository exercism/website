import { useState, useEffect } from 'react'
import { useThemeObserver } from '@/hooks/use-theme-observer'
import { bodyHasClassName } from '@/utils'

type StripeFormTheme = 'light' | 'dark' | 'matrix' | 'pink' | 'paper' | 'amber'

export function useStripeFormTheme(): StripeFormTheme {
  const [theme, setTheme] = useState<StripeFormTheme>('light')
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
    } else if (explicitTheme === 'theme-pink' && !alwaysDark) {
      setTheme('pink')
    } else if (explicitTheme === 'theme-paper' && !alwaysDark) {
      setTheme('paper')
    } else if (explicitTheme === 'theme-amber' && !alwaysDark) {
      setTheme('amber')
    } else setTheme('dark')
  }, [alwaysDark, explicitTheme])

  return theme
}
