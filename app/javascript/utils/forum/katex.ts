// KaTeX and its stylesheet, as one chunk that utils/forum/math.ts loads the
// first time a page has math. Vite gives the chunk its own CSS file, loaded
// with it, and the fonts load only when the math uses them.
import katex from 'katex'
import 'katex/dist/katex.min.css'

export default katex
