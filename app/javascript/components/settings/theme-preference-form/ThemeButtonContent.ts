import { Theme } from '../ThemePreferenceForm'

export const THEMES: Theme[] = [
  {
    label: 'Light',
    value: 'light',
    background: 'white',
    icon: 'exercism-face-gradient',
  },
  {
    label: 'Dark',
    value: 'dark',
    background: '#302b42',
    icon: 'exercism-face-light',
  },
  {
    label: 'System',
    value: 'system',
    background:
      'linear-gradient(90deg, rgba(255,255,255,1) 50%, rgba(48,43,66,1) 50%)',
    icon: 'exercism-face-two-tone',
  },
  {
    label: 'Low Contrast',
    value: 'sepia',
    background: 'white',
    icon: 'exercism-face-sepia',
  },
  {
    label: 'Accessibility dark',
    value: 'accessibility-dark',
    background: '#222',
    icon: 'exercism-face-light',
  },
  {
    label: 'Matrix',
    value: 'matrix',
    background: 'linear-gradient(180deg, #0b3d1a 0%, #030604 100%)',
    icon: 'exercism-face-light',
  },
  {
    label: 'Pink',
    value: 'pink',
    background: '#da1884',
    icon: 'exercism-face-light',
  },
  {
    label: 'Paper',
    value: 'paper',
    background: '#f3efe4',
    icon: 'exercism-face-dark',
  },
  {
    label: 'Amber',
    value: 'amber',
    background: 'linear-gradient(180deg, #3d2600 0%, #070502 100%)',
    icon: 'exercism-face-light',
  },
  {
    label: 'Synthwave',
    value: 'synthwave',
    background:
      'linear-gradient(180deg, #1a1027 0%, #2c1340 66%, #f92aad 88%, #ff8b39 95%, #fede5d 100%)',
    icon: 'exercism-face-light',
  },
]
