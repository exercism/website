import type { StreamParser } from '@codemirror/language'
import type { Extension } from '@codemirror/state'

// The editor page starts loading the track's language alongside CodeMirror
// itself (see components/editor/loadEditor.ts), so CodeMirror can highlight
// the code the first time it draws it. This file therefore only imports
// CodeMirror's own packages when a language needs them.
const loaded = new Map<string, Extension>()

export const loadedLanguage = (language: string): Extension | undefined =>
  loaded.get(language)

export const loadLanguage = async (language: string): Promise<Extension> => {
  const extension = await importLanguage(language)
  loaded.set(language, extension)

  return extension
}

const streamLanguage = async (parser: StreamParser<unknown>) => {
  const { StreamLanguage } = await import('@codemirror/language')

  return StreamLanguage.define(parser)
}

const importLanguage = async (language: string): Promise<Extension> => {
  switch (language) {
    case '8th': {
      const { eighth } = await import('@exercism/codemirror-lang-8th')
      return eighth()
    }
    case 'abap': {
      const { abap } = await import('@exercism/codemirror-lang-abap')
      return abap()
    }
    case 'arm64-assembly': {
      const { arm64Assembly } = await import(
        '@exercism/codemirror-lang-assembly'
      )
      return arm64Assembly()
    }
    case 'arturo': {
      const { arturo } = await import('@exercism/codemirror-lang-arturo')
      return arturo()
    }
    case 'awk': {
      const { awk } = await import('@exercism/codemirror-lang-awk')
      return awk()
    }
    case 'ballerina': {
      const { ballerina } = await import('@exercism/codemirror-lang-ballerina')
      return ballerina()
    }
    case 'bash': {
      const { bash } = await import('@exercism/codemirror-lang-shell')
      return bash()
    }
    case 'batch': {
      const { batch } = await import('@exercism/codemirror-lang-batch')
      return batch()
    }
    case 'c': {
      const { c } = await import('@exercism/codemirror-lang-cpp')
      return c()
    }
    case 'cairo': {
      const { cairo } = await import('@exercism/codemirror-lang-cairo')
      return cairo()
    }
    case 'cfml': {
      const { cfml } = await import('@exercism/codemirror-lang-cfml')
      return cfml()
    }
    case 'clojure': {
      const { clojure } = await import('@exercism/codemirror-lang-clojure')
      return clojure()
    }
    case 'cobol': {
      const { cobol } = await import('@exercism/codemirror-lang-cobol')
      return cobol()
    }
    case 'coffeescript': {
      const { coffeescript } = await import(
        '@exercism/codemirror-lang-coffeescript'
      )
      return coffeescript()
    }
    case 'common-lisp': {
      const { commonLisp } = await import('@exercism/codemirror-lang-lisp')
      return commonLisp()
    }
    case 'cpp': {
      const { cpp } = await import('@exercism/codemirror-lang-cpp')
      return cpp()
    }
    case 'crystal': {
      const { crystal } = await import('@exercism/codemirror-lang-crystal')
      return crystal()
    }
    case 'csharp': {
      const { csharp } = await import('@exercism/codemirror-lang-csharp')
      return csharp()
    }
    case 'd': {
      const { d } = await import('@exercism/codemirror-lang-d')
      return d()
    }
    case 'dart': {
      const { dart } = await import('@exercism/codemirror-lang-dart')
      return dart()
    }
    case 'delphi': {
      const { pascal } = await import('@exercism/codemirror-lang-pascal')
      return pascal()
    }
    case 'dyalog-apl': {
      const { dyalogApl } = await import('@exercism/codemirror-lang-dyalog-apl')
      return dyalogApl()
    }
    case 'elixir': {
      const { elixir } = await import('@exercism/codemirror-lang-elixir')
      return elixir()
    }
    case 'elm': {
      const { elm } = await import('@exercism/codemirror-lang-elm')
      return elm()
    }
    case 'emacs-lisp': {
      const { emacsLisp } = await import('@exercism/codemirror-lang-lisp')
      return emacsLisp()
    }
    case 'erlang': {
      const { erlang } = await import('@exercism/codemirror-lang-erlang')
      return erlang()
    }
    case 'euphoria': {
      const { euphoria } = await import('@exercism/codemirror-lang-euphoria')
      return euphoria()
    }
    case 'factor': {
      const { factor } = await import('@exercism/codemirror-lang-factor')
      return factor()
    }
    case 'fortran': {
      const { fortran } = await import('@exercism/codemirror-lang-fortran')
      return fortran()
    }
    case 'free-pascal': {
      const { pascal } = await import('@exercism/codemirror-lang-pascal')
      return pascal()
    }
    case 'fsharp': {
      const { fsharp } = await import('@exercism/codemirror-lang-fsharp')
      return fsharp()
    }
    case 'futhark': {
      const { futhark } = await import('@exercism/codemirror-lang-futhark')
      return futhark()
    }
    case 'gdscript': {
      const { gdscript } = await import('@exercism/codemirror-lang-gdscript')
      return gdscript()
    }
    case 'gleam': {
      const { gleam } = await import('@exercism/codemirror-lang-gleam')
      return gleam()
    }
    case 'go': {
      const { go } = await import('@codemirror/lang-go')
      return go()
    }
    case 'groovy': {
      const { groovy } = await import('@exercism/codemirror-lang-groovy')
      return groovy()
    }
    case 'haskell': {
      const { haskell } = await import('@exercism/codemirror-lang-haskell')
      return haskell()
    }
    case 'idris': {
      const { idris } = await import('@exercism/codemirror-lang-idris')
      return idris()
    }
    case 'java': {
      const { java } = await import('@exercism/codemirror-lang-java')
      return java()
    }
    case 'javascript':
    case 'typescript': {
      const { javascript } = await import('@codemirror/lang-javascript')
      return javascript()
    }
    case 'j': {
      const { j } = await import('@exercism/codemirror-lang-j')
      return j()
    }
    case 'jq': {
      const { jq } = await import('@exercism/codemirror-lang-jq')
      return jq()
    }
    case 'julia': {
      const { julia } = await import('@exercism/codemirror-lang-julia')
      return julia()
    }
    case 'kotlin': {
      const { kotlin } = await import('@exercism/codemirror-lang-kotlin')
      return kotlin()
    }
    case 'lean': {
      const { lean } = await import('@exercism/codemirror-lang-lean')
      return lean()
    }
    case 'lfe': {
      const { lfe } = await import('@exercism/codemirror-lang-lisp')
      return lfe()
    }
    case 'lua': {
      const { lua } = await import('@exercism/codemirror-lang-lua')
      return lua()
    }
    case 'mips': {
      const { mipsAssembly } = await import(
        '@exercism/codemirror-lang-assembly'
      )
      return mipsAssembly()
    }
    case 'moonscript': {
      const { moonscript } = await import(
        '@exercism/codemirror-lang-moonscript'
      )
      return moonscript()
    }
    case 'nim': {
      const { nim } = await import('@exercism/codemirror-lang-nim')
      return nim()
    }
    case 'objective-c': {
      const { objc } = await import('@exercism/codemirror-lang-cpp')
      return objc()
    }
    case 'ocaml': {
      const { ocaml } = await import('@exercism/codemirror-lang-ocaml')
      return ocaml()
    }
    case 'odin': {
      const { odin } = await import('@exercism/codemirror-lang-odin')
      return odin()
    }
    case 'perl5': {
      const { perl } = await import('@exercism/codemirror-lang-perl')
      return perl()
    }
    case 'pharo-smalltalk': {
      const { pharoSmalltalk } = await import(
        '@exercism/codemirror-lang-pharo-smalltalk'
      )
      return pharoSmalltalk()
    }
    case 'php': {
      const { php } = await import('@exercism/codemirror-lang-php')
      return php()
    }
    case 'powershell': {
      const { powershell } = await import(
        '@exercism/codemirror-lang-powershell'
      )
      return powershell()
    }
    case 'prolog': {
      const { prolog } = await import('@exercism/codemirror-lang-prolog')
      return prolog()
    }
    case 'purescript': {
      const { purescript } = await import(
        '@exercism/codemirror-lang-purescript'
      )
      return purescript()
    }
    case 'pyret': {
      const { pyret } = await import('@exercism/codemirror-lang-pyret')
      return pyret()
    }
    case 'python': {
      const { python } = await import('@codemirror/lang-python')
      return python()
    }
    case 'r': {
      const { r } = await import('@exercism/codemirror-lang-r')
      return r()
    }
    case 'racket': {
      const { racket } = await import('@exercism/codemirror-lang-scheme')
      return racket()
    }
    case 'raku': {
      const { raku } = await import('@exercism/codemirror-lang-raku')
      return raku()
    }
    case 'reasonml': {
      const { reasonml } = await import('@exercism/codemirror-lang-reasonml')
      return reasonml()
    }
    case 'red': {
      const { red } = await import('@exercism/codemirror-lang-red')
      return red()
    }
    case 'rescript': {
      const { rescript } = await import('@exercism/codemirror-lang-rescript')
      return rescript()
    }
    case 'rexx': {
      const { rexx } = await import('@exercism/codemirror-lang-rexx')
      return rexx()
    }
    case 'roc': {
      const { roc } = await import('@exercism/codemirror-lang-roc')
      return roc()
    }
    case 'ruby': {
      const { ruby } = await import('@exercism/codemirror-lang-ruby')
      return ruby()
    }
    case 'rust': {
      const { rust } = await import('@exercism/codemirror-lang-rust')
      return rust()
    }
    case 'scala': {
      const { scala } = await import('@exercism/codemirror-lang-scala')
      return scala()
    }
    case 'scheme': {
      const { scheme } = await import('@exercism/codemirror-lang-scheme')
      return scheme()
    }
    case 'sml': {
      const { sml } = await import('@exercism/codemirror-lang-sml')
      return sml()
    }
    case 'sqlite': {
      const { sql, SQLite } = await import('@codemirror/lang-sql')
      return sql({ dialect: SQLite, upperCaseKeywords: true })
    }
    case 'swift': {
      const { swift } = await import('@exercism/codemirror-lang-swift')
      return swift()
    }
    case 'tcl': {
      const { tcl } = await import('@exercism/codemirror-lang-tcl')
      return tcl()
    }
    case 'uiua': {
      const { uiua } = await import('@exercism/codemirror-lang-uiua')
      return uiua()
    }
    case 'unison': {
      const { unison } = await import('@exercism/codemirror-lang-unison')
      return unison()
    }
    case 'vbnet': {
      const { vbnet } = await import('@exercism/codemirror-lang-vbnet')
      return vbnet()
    }
    case 'vimscript': {
      const { vimscript } = await import('@exercism/codemirror-lang-vimscript')
      return vimscript()
    }
    case 'vlang': {
      const { vlang } = await import('@exercism/codemirror-lang-vlang')
      return vlang()
    }
    case 'wasm': {
      const { wast } = await import('@exercism/codemirror-lang-wast')
      return wast()
    }
    case 'wren': {
      const { wren } = await import('@exercism/codemirror-lang-wren')
      return wren()
    }
    case 'x86-64-assembly': {
      const { x86_64Assembly } = await import(
        '@exercism/codemirror-lang-assembly'
      )
      return x86_64Assembly()
    }
    case 'yamlscript': {
      const { yamlscript } = await import(
        '@exercism/codemirror-lang-yamlscript'
      )
      return yamlscript()
    }
    case 'zig': {
      const { zig } = await import('@exercism/codemirror-lang-zig')
      return zig()
    }

    // Legacy
    case 'ceylon': {
      const { ceylon } = await import('@codemirror/legacy-modes/mode/clike')
      return streamLanguage(ceylon)
    }
    case 'clojurescript': {
      const { clojure } = await import('@codemirror/legacy-modes/mode/clojure')
      return streamLanguage(clojure)
    }
    case 'forth': {
      const { forth } = await import('@codemirror/legacy-modes/mode/forth')
      return streamLanguage(forth)
    }
    case 'gnu-apl': {
      const { apl } = await import('@codemirror/legacy-modes/mode/apl')
      return streamLanguage(apl)
    }
    case 'haxe': {
      const { haxe } = await import('@codemirror/legacy-modes/mode/haxe')
      return streamLanguage(haxe)
    }
    case 'plsql': {
      const { plSQL } = await import('@codemirror/legacy-modes/mode/sql')
      return streamLanguage(plSQL)
    }
    case 'system-verilog': {
      const { verilog } = await import('@codemirror/legacy-modes/mode/verilog')
      return streamLanguage(verilog)
    }
    default:
      return []
  }
}
