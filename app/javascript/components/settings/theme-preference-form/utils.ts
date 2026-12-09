export function setThemeClassName(theme: string): void {
  const themeData = grabCurrentTheme()
  if (!themeData) return

  const { body, currentTheme } = themeData
  const newTheme = `theme-${theme}`

  if (newTheme === currentTheme) {
    return
  }

  if (!currentTheme) {
    body.classList.add(newTheme)
  } else {
    body.classList.replace(currentTheme, newTheme)
  }
}

export function grabCurrentTheme():
  | {
      body: HTMLBodyElement
      currentTheme: string | undefined
    }
  | undefined {
  const body = document.querySelector('body')
  if (!body) return
  return { body, currentTheme: body.classList.value.match(/theme-\S+/)?.[0] }
}
