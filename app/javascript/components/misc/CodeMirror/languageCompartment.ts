import { StreamLanguage } from '@codemirror/language'
import { Compartment, Extension } from '@codemirror/state'

const compartment = new Compartment()

export const loadLanguageCompartment = async (
  language: string
): Promise<Extension> => {
  switch (language) {
    case '8th': {
      const { eighth } = await import('@exercism/codemirror-lang-8th')
      return compartment.of(eighth())
    }
    case 'abap': {
      const { abap } = await import('@exercism/codemirror-lang-abap')
      return compartment.of(abap())
    }
    case 'arm64-assembly': {
      const { arm64Assembly } = await import(
        '@exercism/codemirror-lang-assembly'
      )
      return compartment.of(arm64Assembly())
    }
    case 'arturo': {
      const { arturo } = await import('@exercism/codemirror-lang-arturo')
      return compartment.of(arturo())
    }
    case 'awk': {
      const { awk } = await import('@exercism/codemirror-lang-awk')
      // 3.0.0's linter marks valid code in 12 of the track's 93 example
      // solutions. Turn it back on with the release of
      // https://github.com/exercism/codemirror-lang-awk/pull/10.
      return compartment.of(awk({ lint: false }))
    }
    case 'ballerina': {
      const { ballerina } = await import('@exercism/codemirror-lang-ballerina')
      return compartment.of(ballerina())
    }
    case 'bash': {
      const { bash } = await import('@exercism/codemirror-lang-shell')
      return compartment.of(bash())
    }
    case 'batch': {
      const { batch } = await import('@exercism/codemirror-lang-batch')
      return compartment.of(batch())
    }
    case 'c': {
      const { c } = await import('@exercism/codemirror-lang-cpp')
      return compartment.of(c())
    }
    case 'cairo': {
      const { cairo } = await import('@exercism/codemirror-lang-cairo')
      return compartment.of(cairo())
    }
    case 'cfml': {
      const { cfml } = await import('@exercism/codemirror-lang-cfml')
      return compartment.of(cfml())
    }
    case 'clojure': {
      const { clojure } = await import('@exercism/codemirror-lang-clojure')
      return compartment.of(clojure())
    }
    case 'cobol': {
      const { cobol } = await import('@exercism/codemirror-lang-cobol')
      return compartment.of(cobol())
    }
    case 'coffeescript': {
      const { coffeescript } = await import(
        '@exercism/codemirror-lang-coffeescript'
      )
      return compartment.of(coffeescript())
    }
    case 'common-lisp': {
      const { commonLisp } = await import('@exercism/codemirror-lang-lisp')
      return compartment.of(commonLisp())
    }
    case 'cpp': {
      const { cpp } = await import('@exercism/codemirror-lang-cpp')
      return compartment.of(cpp())
    }
    case 'crystal': {
      const { crystal } = await import('@exercism/codemirror-lang-crystal')
      return compartment.of(crystal())
    }
    case 'csharp': {
      const { csharp } = await import('@exercism/codemirror-lang-csharp')
      return compartment.of(csharp())
    }
    case 'd': {
      const { d } = await import('@exercism/codemirror-lang-d')
      return compartment.of(d())
    }
    case 'dart': {
      const { dart } = await import('@exercism/codemirror-lang-dart')
      return compartment.of(dart())
    }
    case 'delphi': {
      const { pascal } = await import('@exercism/codemirror-lang-pascal')
      return compartment.of(pascal())
    }
    case 'elixir': {
      const { elixir } = await import('@exercism/codemirror-lang-elixir')
      return compartment.of(elixir())
    }
    case 'elm': {
      const { elm } = await import('@exercism/codemirror-lang-elm')
      return compartment.of(elm())
    }
    case 'emacs-lisp': {
      const { emacsLisp } = await import('@exercism/codemirror-lang-lisp')
      return compartment.of(emacsLisp())
    }
    case 'erlang': {
      const { erlang } = await import('@exercism/codemirror-lang-erlang')
      return compartment.of(erlang())
    }
    case 'euphoria': {
      const { euphoria } = await import('@exercism/codemirror-lang-euphoria')
      return compartment.of(euphoria())
    }
    case 'factor': {
      const { factor } = await import('@exercism/codemirror-lang-factor')
      return compartment.of(factor())
    }
    case 'fortran': {
      const { fortran } = await import('@exercism/codemirror-lang-fortran')
      return compartment.of(fortran())
    }
    case 'free-pascal': {
      const { pascal } = await import('@exercism/codemirror-lang-pascal')
      return compartment.of(pascal())
    }
    case 'fsharp': {
      const { fsharp } = await import('@exercism/codemirror-lang-fsharp')
      return compartment.of(fsharp())
    }
    case 'futhark': {
      const { futhark } = await import('@exercism/codemirror-lang-futhark')
      return compartment.of(futhark())
    }
    case 'gdscript': {
      const { gdscript } = await import('@exercism/codemirror-lang-gdscript')
      return compartment.of(gdscript())
    }
    case 'gleam': {
      const { gleam } = await import('@exercism/codemirror-lang-gleam')
      return compartment.of(gleam())
    }
    case 'go': {
      const { go } = await import('@codemirror/lang-go')
      return compartment.of(go())
    }
    case 'groovy': {
      const { groovy } = await import('@exercism/codemirror-lang-groovy')
      return compartment.of(groovy())
    }
    case 'haskell': {
      const { haskell } = await import('@exercism/codemirror-lang-haskell')
      return compartment.of(haskell())
    }
    case 'idris': {
      const { idris } = await import('@exercism/codemirror-lang-idris')
      return compartment.of(idris())
    }
    case 'java': {
      const { java } = await import('@exercism/codemirror-lang-java')
      return compartment.of(java())
    }
    case 'javascript':
    case 'typescript': {
      const { javascript } = await import('@codemirror/lang-javascript')
      return compartment.of(javascript())
    }
    case 'jq': {
      const { jq } = await import('@exercism/codemirror-lang-jq')
      return compartment.of(jq())
    }
    case 'julia': {
      const { julia } = await import('@exercism/codemirror-lang-julia')
      return compartment.of(julia())
    }
    case 'kotlin': {
      const { kotlin } = await import('@exercism/codemirror-lang-kotlin')
      return compartment.of(kotlin())
    }
    case 'lean': {
      const { lean } = await import('@exercism/codemirror-lang-lean')
      return compartment.of(lean())
    }
    case 'lfe': {
      const { lfe } = await import('@exercism/codemirror-lang-lisp')
      return compartment.of(lfe())
    }
    case 'lua': {
      const { lua } = await import('@exercism/codemirror-lang-lua')
      return compartment.of(lua())
    }
    case 'mips': {
      const { mipsAssembly } = await import(
        '@exercism/codemirror-lang-assembly'
      )
      return compartment.of(mipsAssembly())
    }
    case 'moonscript': {
      const { moonscript } = await import(
        '@exercism/codemirror-lang-moonscript'
      )
      return compartment.of(moonscript())
    }
    case 'nim': {
      const { nim } = await import('@exercism/codemirror-lang-nim')
      return compartment.of(nim())
    }
    case 'objective-c': {
      const { objc } = await import('@exercism/codemirror-lang-cpp')
      return compartment.of(objc())
    }
    case 'ocaml': {
      const { ocaml } = await import('@exercism/codemirror-lang-ocaml')
      return compartment.of(ocaml())
    }
    case 'odin': {
      const { odin } = await import('@exercism/codemirror-lang-odin')
      return compartment.of(odin())
    }
    case 'perl5': {
      const { perl } = await import('@exercism/codemirror-lang-perl')
      return compartment.of(perl())
    }
    case 'pharo-smalltalk': {
      const { pharoSmalltalk } = await import(
        '@exercism/codemirror-lang-pharo-smalltalk'
      )
      return compartment.of(pharoSmalltalk())
    }
    case 'php': {
      const { php } = await import('@exercism/codemirror-lang-php')
      return compartment.of(php())
    }
    case 'powershell': {
      const { powershell } = await import(
        '@exercism/codemirror-lang-powershell'
      )
      return compartment.of(powershell())
    }
    case 'prolog': {
      const { prolog } = await import('@exercism/codemirror-lang-prolog')
      return compartment.of(prolog())
    }
    case 'purescript': {
      const { purescript } = await import(
        '@exercism/codemirror-lang-purescript'
      )
      return compartment.of(purescript())
    }
    case 'pyret': {
      const { pyret } = await import('@exercism/codemirror-lang-pyret')
      return compartment.of(pyret())
    }
    case 'python': {
      const { python } = await import('@codemirror/lang-python')
      return compartment.of(python())
    }
    case 'r': {
      const { r } = await import('@exercism/codemirror-lang-r')
      return compartment.of(r())
    }
    case 'racket': {
      const { racket } = await import('@exercism/codemirror-lang-scheme')
      return compartment.of(racket())
    }
    case 'raku': {
      const { raku } = await import('@exercism/codemirror-lang-raku')
      return compartment.of(raku())
    }
    case 'reasonml': {
      const { reasonml } = await import('@exercism/codemirror-lang-reasonml')
      return compartment.of(reasonml())
    }
    case 'red': {
      const { red } = await import('@exercism/codemirror-lang-red')
      return compartment.of(red())
    }
    case 'rescript': {
      const { rescript } = await import('@exercism/codemirror-lang-rescript')
      return compartment.of(rescript())
    }
    case 'roc': {
      const { roc } = await import('@exercism/codemirror-lang-roc')
      return compartment.of(roc())
    }
    case 'ruby': {
      const { ruby } = await import('@exercism/codemirror-lang-ruby')
      return compartment.of(ruby())
    }
    case 'rust': {
      const { rust } = await import('@exercism/codemirror-lang-rust')
      return compartment.of(rust())
    }
    case 'scala': {
      const { scala } = await import('@exercism/codemirror-lang-scala')
      return compartment.of(scala())
    }
    case 'scheme': {
      const { scheme } = await import('@exercism/codemirror-lang-scheme')
      return compartment.of(scheme())
    }
    case 'sml': {
      const { sml } = await import('@exercism/codemirror-lang-sml')
      return compartment.of(sml())
    }
    case 'sqlite': {
      const { sql, SQLite } = await import('@codemirror/lang-sql')
      return compartment.of(sql({ dialect: SQLite, upperCaseKeywords: true }))
    }
    case 'swift': {
      const { swift } = await import('@exercism/codemirror-lang-swift')
      return compartment.of(swift())
    }
    case 'tcl': {
      const { tcl } = await import('@exercism/codemirror-lang-tcl')
      return compartment.of(tcl())
    }
    case 'uiua': {
      const { uiua } = await import('@exercism/codemirror-lang-uiua')
      return compartment.of(uiua())
    }
    case 'unison': {
      const { unison } = await import('@exercism/codemirror-lang-unison')
      return compartment.of(unison())
    }
    case 'vbnet': {
      const { vbnet } = await import('@exercism/codemirror-lang-vbnet')
      return compartment.of(vbnet())
    }
    case 'vimscript': {
      const { vimscript } = await import('@exercism/codemirror-lang-vimscript')
      return compartment.of(vimscript())
    }
    case 'vlang': {
      const { vlang } = await import('@exercism/codemirror-lang-vlang')
      return compartment.of(vlang())
    }
    case 'wasm': {
      const { wast } = await import('@exercism/codemirror-lang-wast')
      return compartment.of(wast())
    }
    case 'wren': {
      const { wren } = await import('@exercism/codemirror-lang-wren')
      return compartment.of(wren())
    }
    case 'x86-64-assembly': {
      const { x86_64Assembly } = await import(
        '@exercism/codemirror-lang-assembly'
      )
      return compartment.of(x86_64Assembly())
    }
    case 'yamlscript': {
      const { yamlscript } = await import(
        '@exercism/codemirror-lang-yamlscript'
      )
      return compartment.of(yamlscript())
    }
    case 'zig': {
      const { zig } = await import('@exercism/codemirror-lang-zig')
      return compartment.of(zig())
    }

    // Legacy
    case 'ceylon': {
      const { ceylon } = await import('@codemirror/legacy-modes/mode/clike')
      return compartment.of(StreamLanguage.define(ceylon))
    }
    case 'clojurescript': {
      const { clojure } = await import('@codemirror/legacy-modes/mode/clojure')
      return compartment.of(StreamLanguage.define(clojure))
    }
    case 'forth': {
      const { forth } = await import('@codemirror/legacy-modes/mode/forth')
      return compartment.of(StreamLanguage.define(forth))
    }
    case 'gnu-apl': {
      const { apl } = await import('@codemirror/legacy-modes/mode/apl')
      return compartment.of(StreamLanguage.define(apl))
    }
    case 'haxe': {
      const { haxe } = await import('@codemirror/legacy-modes/mode/haxe')
      return compartment.of(StreamLanguage.define(haxe))
    }
    case 'plsql': {
      const { plSQL } = await import('@codemirror/legacy-modes/mode/sql')
      return compartment.of(StreamLanguage.define(plSQL))
    }
    case 'system-verilog': {
      const { verilog } = await import('@codemirror/legacy-modes/mode/verilog')
      return compartment.of(StreamLanguage.define(verilog))
    }
    default:
      return []
  }
}
