// The textarea properties that change where text wraps. The mirror copies them.
const MIRRORED_PROPERTIES = [
  'boxSizing',
  'width',
  'height',
  'overflowX',
  'overflowY',
  'borderTopWidth',
  'borderRightWidth',
  'borderBottomWidth',
  'borderLeftWidth',
  'paddingTop',
  'paddingRight',
  'paddingBottom',
  'paddingLeft',
  'fontStyle',
  'fontVariant',
  'fontWeight',
  'fontSize',
  'lineHeight',
  'fontFamily',
  'letterSpacing',
  'tabSize',
  'textTransform',
  'wordSpacing',
  'whiteSpace',
  'wordWrap',
] as const

/**
 * Where the character at `position` sits inside a textarea, in pixels from the
 * textarea's top-left corner (after scrolling). Browsers don't expose this, so
 * we copy the textarea's text and styles into a hidden div and measure a
 * marker placed at that position. The mention menu uses it to open at the caret.
 */
export function getCaretCoordinates(
  textarea: HTMLTextAreaElement,
  position: number
): { top: number; left: number; height: number } {
  const mirror = document.createElement('div')
  const style = window.getComputedStyle(textarea)
  MIRRORED_PROPERTIES.forEach((property) => {
    mirror.style[property] = style[property]
  })
  mirror.style.position = 'absolute'
  mirror.style.visibility = 'hidden'
  mirror.style.top = '0'
  mirror.style.whiteSpace = 'pre-wrap'
  mirror.style.overflowWrap = 'break-word'

  mirror.textContent = textarea.value.slice(0, position)
  const marker = document.createElement('span')
  marker.textContent = textarea.value.slice(position) || '.'
  mirror.appendChild(marker)
  document.body.appendChild(mirror)

  const lineHeight =
    parseFloat(style.lineHeight) || parseFloat(style.fontSize) * 1.5
  const coordinates = {
    top: marker.offsetTop - textarea.scrollTop,
    left: marker.offsetLeft - textarea.scrollLeft,
    height: lineHeight,
  }
  document.body.removeChild(mirror)
  return coordinates
}
