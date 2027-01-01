// A short program for each track that has an Exercism grammar.
//
// language: the name the grammar gives itself. Some tracks share a grammar.
// code: ‸ marks where the completions are asked for.
// keyword, afterWord and declared: what to type there, and the completion it
//   should offer. afterWord types another word first, and the declared name is
//   one the code declares.
export type GrammarSample = {
  slug: string
  language: string
  keyword: [string, string]
  afterWord: [string, string]
  declared: [string, string]
  code: string
}

export const GRAMMAR_SAMPLES: GrammarSample[] = [
  {
    slug: '8th',
    language: '8th',
    keyword: ['loo', 'loop'],
    afterWord: ['dup s:l', 's:len'],
    declared: ['gree', 'greeting'],
    code: `\\ Greets someone
: greeting \\ s -- s
  "Hello, " swap s:+ ;

: greet \\ s -- s
  s:len 10 n:>
  if greeting else drop "Hi" then ‸ ;
`,
  },
  {
    slug: 'abap',
    language: 'abap',
    keyword: ['WHI', 'WHILE'],
    afterWord: ['IF strl', 'strlen'],
    declared: ['gree', 'greeting'],
    code: `CLASS zcl_greeter DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS greet IMPORTING name TYPE string RETURNING VALUE(result) TYPE string.
ENDCLASS.

CLASS zcl_greeter IMPLEMENTATION.
  METHOD greet.
    " Greets someone
    DATA greeting TYPE string.
    greeting = 'Hello'.
    ‸
    IF strlen( name ) > 10.
      result = greeting.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
`,
  },
  {
    slug: 'arm64-assembly',
    language: 'arm64-assembly',
    keyword: ['mo', 'mov'],
    afterWord: ['mov s', 'sp'],
    declared: ['adr x0, gree', 'greeting'],
    code: `        .section .rodata
greeting:
        .string "Hello"

        .text
        .globl greet
// Greets someone
greet:
        mov     x1, #10
        ‸
        adrp    x0, greeting
        cmp     x1, #3
        b.gt    greet
        ret
`,
  },
  {
    slug: 'ballerina',
    language: 'ballerina',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `import ballerina/io;

// Greets someone
public function greet(string name) returns string {
    string greeting = "Hello, " + name;
    ‸
    if name.length() > 10 {
        io:println(greeting);
        return greeting;
    }
    return "Hi";
}
`,
  },
  {
    slug: 'bash',
    language: 'shell',
    keyword: ['whi', 'while'],
    afterWord: ['if tru', 'true'],
    declared: ['gree', 'greeting'],
    code: `#!/usr/bin/env bash
# Greets someone
greeting="Hello"
main() {
  local name=$1
  ‸
  if [[ -n $name ]]; then
    echo "$greeting, \${name}" 42
  fi
}
main "$@"
`,
  },
  {
    slug: 'batch',
    language: 'batch',
    keyword: ['got', 'goto'],
    afterWord: ['if no', 'not'],
    declared: ['echo %gree', '%greeting%'],
    code: `@echo off
rem Greets someone
set "greeting=Hello"
set /a count=10
if %count% gtr 3 (
    echo %greeting%, %1
)
‸
goto :greetings

:greetings
exit /b 0
`,
  },
  {
    slug: 'c',
    language: 'cpp',
    keyword: ['whi', 'while'],
    afterWord: ['return siz', 'sizeof'],
    declared: ['tot', 'total'],
    code: `#include <stdio.h>

// Adds up the numbers
int sum(int count) {
  int total = 0;
  for (int i = 1; i <= count; i++) {
    total += i;
  }
  ‸
  printf("%d\\n", total);
  return total;
}
`,
  },
  {
    slug: 'cairo',
    language: 'cairo',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `// Greets someone
pub fn greet(name: ByteArray) -> ByteArray {
    let greeting: ByteArray = "Hello";
    ‸
    if name.len() > 10 {
        return greeting;
    }
    "Hi"
}
`,
  },
  {
    slug: 'cfml',
    language: 'cfml',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `component {

  // Greets someone
  function greet( name ) {
    var greeting = "Hello, " & name;
    ‸
    if ( len( name ) > 10 ) {
      return greeting;
    }
    return "Hi";
  }

}
`,
  },
  {
    slug: 'clojure',
    language: 'clojure',
    keyword: ['whe', 'when'],
    afterWord: ['if eve', 'even?'],
    declared: ['gree', 'greeting'],
    code: `(ns two-fer)

;; Greets someone
(defn greet [greeting]
  (let [length (count "Hello")]
    (if (> length 3)
      (str greeting :hello)
      (‸))))
`,
  },
  {
    slug: 'cobol',
    language: 'cobol',
    keyword: ['PERF', 'PERFORM'],
    afterWord: ['MOVE SPA', 'SPACES'],
    declared: ['WS-G', 'WS-GREETING'],
    code: `       IDENTIFICATION DIVISION.
       PROGRAM-ID. GREETER.
      * Greets someone
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-GREETING PIC X(5) VALUE "Hello".
       01 WS-COUNT PIC 9(2) VALUE 3.
       PROCEDURE DIVISION.
       GREET.
           ‸
           MOVE "Hi" TO WS-GREETING.
           ADD 1 TO WS-COUNT.
           STOP RUN.
`,
  },
  {
    slug: 'coffeescript',
    language: 'coffeescript',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `# Greets someone
class Greeter
  greet: (name) ->
    greeting = "Hello, #{name}"
    ‸
    if name.length > 10
      return greeting
    'Hi'

module.exports = Greeter
`,
  },
  {
    slug: 'common-lisp',
    language: 'lisp',
    keyword: ['defm', 'defmacro'],
    afterWord: ['list mapca', 'mapcar'],
    declared: ['gree', 'greeting'],
    code: `(defpackage :two-fer
  (:use :cl))

;; Greets someone
(defun greet (greeting)
  (let ((count 3))
    (when (> count 2)
      (format nil "~a" greeting)
      (‸))))
`,
  },
  {
    slug: 'cpp',
    language: 'cpp',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `#include <string>

namespace two_fer {

// Greets someone
std::string greet(const std::string& name) {
  std::string greeting{"Hello, "};
  ‸
  if (name.size() > 10) {
    return greeting + name;
  }
  return "Hi";
}

}  // namespace two_fer
`,
  },
  {
    slug: 'crystal',
    language: 'crystal',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `# Greets someone
class Greeter
  def greet(name : String) : String
    greeting = "Hello, #{name}"
    ‸
    if name.size > 10
      greeting
    else
      "Hi"
    end
  end
end
`,
  },
  {
    slug: 'csharp',
    language: 'csharp',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `using System;

public static class Greeter
{
    // Greets someone
    public static string Greet(string name)
    {
        var greeting = $"Hello, {name}";
        ‸
        if (name.Length > 10)
        {
            return greeting;
        }
        return "Hi";
    }
}
`,
  },
  {
    slug: 'd',
    language: 'd',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `module greeter;

import std.conv : to;

// Greets someone
string greet(string name)
{
    auto greeting = "Hello, " ~ name;
    ‸
    if (name.length > 10)
    {
        return greeting;
    }
    return "Hi";
}
`,
  },
  {
    slug: 'dart',
    language: 'dart',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `class Greeter {
  // Greets someone
  String greet(String name) {
    var greeting = 'Hello, $name';
    ‸
    if (name.length > 10) {
      return greeting;
    }
    return 'Hi';
  }
}
`,
  },
  {
    slug: 'delphi',
    language: 'pascal',
    keyword: ['whi', 'while'],
    afterWord: ['if no', 'not'],
    declared: ['Gree', 'Greeting'],
    code: `unit uGreeter;

interface

function Greet(const Name: string): string;

implementation

// Greets someone
function Greet(const Name: string): string;
var
  Greeting: string;
begin
  Greeting := 'Hello';
  ‸
  if Length(Name) > 10 then
    Result := Greeting;
end;

end.
`,
  },
  {
    slug: 'dyalog-apl',
    language: 'dyalog-apl',
    keyword: [':Whi', ':While'],
    afterWord: ['x←⎕UC', '⎕UCS'],
    declared: ['gree', 'greeting'],
    code: `⍝ Greets someone
Greet←{
    greeting←'Hello, ',⍵
    10<≢⍵:greeting
    ‸
    'Hi'
}
`,
  },
  {
    slug: 'elixir',
    language: 'elixir',
    keyword: ['unl', 'unless'],
    afterWord: ['if fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `defmodule Greeter do
  # Greets someone
  def greet(name) do
    greeting = "Hello, #{name}"
    ‸
    if String.length(name) > 10 do
      greeting
    else
      :hi
    end
  end
end
`,
  },
  {
    slug: 'elm',
    language: 'elm',
    keyword: ['ca', 'case'],
    afterWord: ['if Tru', 'True'],
    declared: ['gree', 'greeting'],
    code: `module Greeter exposing (greet)

-- Greets someone


greet : String -> String
greet name =
    let
        greeting =
            "Hello, " ++ name
    in
    if String.length name > 10 then
        greeting

    else
        ‸
        "Hi"
`,
  },
  {
    slug: 'emacs-lisp',
    language: 'lisp',
    keyword: ['def', 'defun'],
    afterWord: ['list mapca', 'mapcar'],
    declared: ['gree', 'greeting'],
    code: `;;; greeter.el --- Greeter  -*- lexical-binding: t; -*-

(defun greet (greeting)
  "Greet someone."
  (let ((count 3))
    (when (> count 2)
      (concat greeting "!")
      (‸))))

(provide 'greeter)
`,
  },
  {
    slug: 'erlang',
    language: 'erlang',
    keyword: ['cas', 'case'],
    afterWord: ['case leng', 'length'],
    declared: ['Gree', 'Greeting'],
    code: `-module(greeter).
-export([greet/1]).

%% Greets someone
greet(Name) ->
    Greeting = "Hello, " ++ Name,
    ‸
    case length(Name) > 10 of
        true -> Greeting;
        false -> hi
    end.
`,
  },
  {
    slug: 'euphoria',
    language: 'euphoria',
    keyword: ['whi', 'while'],
    afterWord: ['return leng', 'length'],
    declared: ['gree', 'greeting'],
    code: `-- Greets someone
public function greet(sequence name)
    sequence greeting = "Hello, " & name
    ‸
    if length(name) > 10 then
        return greeting
    end if
    return "Hi"
end function
`,
  },
  {
    slug: 'factor',
    language: 'factor',
    keyword: ['whi', 'while'],
    afterWord: ['dup whi', 'while'],
    declared: ['gree', 'greeting'],
    code: `USING: kernel math sequences ;
IN: greeter

! Greets someone
: greeting ( name -- str )
    "Hello, " prepend ;

: greet ( name -- str )
    dup length 10 >
    [ greeting ] [ drop "Hi" ] if ‸ ;
`,
  },
  {
    slug: 'fortran',
    language: 'fortran',
    keyword: ['cal', 'call'],
    afterWord: ['do whi', 'while'],
    declared: ['gree', 'greeting'],
    code: `module greeter
  implicit none
contains

  ! Greets someone
  function greet(count) result(greeting)
    integer, intent(in) :: count
    character(len=5) :: greeting
    greeting = 'Hi'
    ‸
    if (count > 10) then
      greeting = 'Hello'
    end if
  end function greet

end module greeter
`,
  },
  {
    slug: 'free-pascal',
    language: 'pascal',
    keyword: ['whi', 'while'],
    afterWord: ['if no', 'not'],
    declared: ['Gree', 'Greeting'],
    code: `unit Greeter;

{$mode ObjFPC}{$H+}

interface

function Greet(const Name: string): string;

implementation

// Greets someone
function Greet(const Name: string): string;
var
  Greeting: string;
begin
  Greeting := 'Hello';
  ‸
  if Length(Name) > 10 then
    Result := Greeting;
end;

end.
`,
  },
  {
    slug: 'fsharp',
    language: 'fsharp',
    keyword: ['whi', 'while'],
    afterWord: ['if fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `module Greeter

// Greets someone
let greet (name: string) =
    let greeting = "Hello, " + name
    ‸
    if name.Length > 10 then
        greeting
    else
        "Hi"
`,
  },
  {
    slug: 'futhark',
    language: 'futhark',
    keyword: ['loo', 'loop'],
    afterWord: ['if tru', 'true'],
    declared: ['tot', 'total'],
    code: `-- Adds up the numbers
def sum (numbers: []i32): i32 =
  let total = reduce (+) 0 numbers
  let message = "Hello"
  in if length numbers > 10
     then total
     else ‸ 0
`,
  },
  {
    slug: 'gdscript',
    language: 'gdscript',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `extends Node

# Greets someone
func greet(name: String) -> String:
	var greeting = "Hello, %s" % name
	‸
	if name.length() > 10:
		return greeting
	return "Hi"
`,
  },
  {
    slug: 'groovy',
    language: 'groovy',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `class Greeter {
    // Greets someone
    static String greet(String name) {
        def greeting = "Hello, \${name}"
        ‸
        if (name.size() > 10) {
            return greeting
        }
        return 'Hi'
    }
}
`,
  },
  {
    slug: 'haskell',
    language: 'haskell',
    keyword: ['cas', 'case'],
    afterWord: ['if Tru', 'True'],
    declared: ['gree', 'greeting'],
    code: `module Greeter (greet) where

import Data.Char (toUpper)

-- Greets someone
greet :: String -> String
greet name
  | length name > 10 = greeting
  | otherwise = map toUpper ‸ "hi"
  where
    greeting = "Hello, " ++ name
`,
  },
  {
    slug: 'idris',
    language: 'idris',
    keyword: ['cas', 'case'],
    afterWord: ['if Tru', 'True'],
    declared: ['gree', 'greeting'],
    code: `module Greeter

import Data.String

-- Greets someone
export
greet : String -> IO ()
greet name = do
  let greeting = "Hello, " ++ name
  ‸
  if length name > 10
    then putStrLn greeting
    else putStrLn "Hi"
`,
  },
  {
    slug: 'java',
    language: 'java',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `class Greeter {
    // Greets someone
    String greet(String name) {
        String greeting = "Hello, " + name;
        ‸
        if (name.length() > 10) {
            return greeting;
        }
        return "Hi";
    }
}
`,
  },
  {
    slug: 'j',
    language: 'j',
    keyword: ['whi', 'while.'],
    afterWord: ['x=. joinstr', 'joinstring'],
    declared: ['gree', 'greeting'],
    code: `NB. Greets someone
greet=: monad define
  greeting=. 'Hello, ' , y
  if. 10 < # y do. greeting return. end.
  ‸
  'Hi'
)
`,
  },
  {
    slug: 'jq',
    language: 'jq',
    keyword: ['red', 'reduce'],
    afterWord: [', if no', 'not'],
    declared: ['gree', 'greeting'],
    code: `# Greets someone
def greeting($name):
  "Hello, \\($name)";

if (.name | length) > 10 then
  greeting(.name) ‸
else
  "Hi"
end
`,
  },
  {
    slug: 'julia',
    language: 'julia',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `# Greets someone
function greet(name)
    greeting = "Hello, $name"
    ‸
    if length(name) > 10
        return greeting
    end
    return 'H'
end
`,
  },
  {
    slug: 'kotlin',
    language: 'kotlin',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `class Greeter {
    // Greets someone
    fun greet(name: String): String {
        val greeting = "Hello, $name"
        ‸
        if (name.length > 10) {
            return greeting
        }
        return "Hi"
    }
}
`,
  },
  {
    slug: 'lfe',
    language: 'lfe',
    keyword: ['cas', 'case'],
    afterWord: ['list cas', 'case'],
    declared: ['gree', 'greeting'],
    code: `(defmodule greeter
  (export (greet 1)))

;; Greets someone
(defun greet (greeting)
  (let ((count 3))
    (if (> count 2)
      (++ greeting "!")
      (‸))))
`,
  },
  {
    slug: 'lua',
    language: 'lua',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `local Greeter = {}

-- Greets someone
function Greeter.greet(name)
  local greeting = 'Hello, ' .. name
  ‸
  if #name > 10 then
    return greeting
  end
  return 'Hi'
end

return Greeter
`,
  },
  {
    slug: 'mips',
    language: 'mips-assembly',
    keyword: ['ad', 'add'],
    afterWord: ['li $t', '$t0'],
    declared: ['la $a0, gree', 'greeting'],
    code: `.data
greeting: .asciiz "Hello"

.text
.globl greet
# Greets someone
greet:
        li      $t0, 10
        ‸
        la      $a0, greeting
        bgt     $t0, 3, greet
        jr      $ra
`,
  },
  {
    slug: 'nim',
    language: 'nim',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `import std/strutils

# Greets someone
proc greet*(name: string): string =
  let greeting = "Hello, " & name
  ‸
  if name.len > 10:
    result = greeting
  else:
    result = "Hi"
`,
  },
  {
    slug: 'objective-c',
    language: 'objc',
    keyword: ['whi', 'while'],
    afterWord: ['return YE', 'YES'],
    declared: ['gree', 'greeting'],
    code: `#import "Greeter.h"

@implementation Greeter

// Greets someone
- (NSString *)greet:(NSString *)name {
    NSString *greeting = @"Hello";
    ‸
    if ([name length] > 10) {
        return greeting;
    }
    return @"Hi";
}

@end
`,
  },
  {
    slug: 'ocaml',
    language: 'ocaml',
    keyword: ['mat', 'match'],
    afterWord: ['if tru', 'true'],
    declared: ['gree', 'greeting'],
    code: `open Base

(* Greets someone *)
let greet name =
  let greeting = "Hello, " ^ name in
  if String.length name > 10 then
    greeting
  else
    ‸
    "Hi"
`,
  },
  {
    slug: 'odin',
    language: 'odin',
    keyword: ['swi', 'switch'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `package greeter

import "core:fmt"

// Greets someone
greet :: proc(name: string) -> string {
	greeting := "Hello"
	‸
	if len(name) > 10 {
		fmt.println(greeting)
		return greeting
	}
	return "Hi"
}
`,
  },
  {
    slug: 'perl5',
    language: 'perl',
    keyword: ['whi', 'while'],
    afterWord: ['return ucf', 'ucfirst'],
    declared: ['$gree', '$greeting'],
    code: `package Greeter;

use strict;
use warnings;

# Greets someone
sub greet {
    my ($name) = @_;
    my $greeting = "Hello, $name";
    ‸
    if ( length $name > 10 ) {
        return $greeting;
    }
    return 'Hi';
}

1;
`,
  },
  {
    slug: 'pharo-smalltalk',
    language: 'pharo-smalltalk',
    keyword: ['sel', 'self'],
    afterWord: ['aName ifT', 'ifTrue:'],
    declared: ['gree', 'greeting'],
    code: `"Greets someone"
Class {
	#name : #Greeter,
	#superclass : #Object,
	#category : #'Exercism-Greeter'
}

{ #category : #greeting }
Greeter >> greet: aName [
	| greeting |
	greeting := 'Hello, ' , aName.
	‸
	aName size > 10 ifTrue: [ ^ greeting ].
	^ 'Hi'
]
`,
  },
  {
    slug: 'php',
    language: 'php',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['$gree', '$greeting'],
    code: `<?php

declare(strict_types=1);

class Greeter
{
    // Greets someone
    public function greet(string $name): string
    {
        $greeting = "Hello, $name";
        ‸
        if (strlen($name) > 10) {
            return $greeting;
        }
        return 'Hi';
    }
}
`,
  },
  {
    slug: 'powershell',
    language: 'powershell',
    keyword: ['whi', 'while'],
    afterWord: ['return $fal', '$false'],
    declared: ['$gree', '$greeting'],
    code: `Function Get-Greeting {
    <#
    .SYNOPSIS
    Greets someone
    #>
    Param(
        [string]$Name
    )
    $greeting = "Hello, $Name"
    ‸
    if ($Name.Length -gt 10) {
        return $greeting
    }
    return 'Hi'
}
`,
  },
  {
    slug: 'prolog',
    language: 'prolog',
    keyword: ['fin', 'findall'],
    afterWord: ['Length is mo', 'mod'],
    declared: ['Gree', 'Greeting'],
    code: `:- module(greeter, [greet/2]).

% Greets someone
greet(Name, Greeting) :-
    string_length(Name, Length),
    Length > 10,
    ‸
    string_concat("Hello, ", Name, Greeting).
`,
  },
  {
    slug: 'purescript',
    language: 'purescript',
    keyword: ['cas', 'case'],
    afterWord: ['if tru', 'true'],
    declared: ['gree', 'greeting'],
    code: `module Greeter where

import Prelude
import Data.String (length)

-- Greets someone
greet :: String -> String
greet name =
  let
    greeting = "Hello, " <> name
  in
    if length name > 10 then greeting
    else ‸ "Hi"
`,
  },
  {
    slug: 'pyret',
    language: 'pyret',
    keyword: ['cas', 'cases'],
    afterWord: ['if fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `use context starter2024

# Greets someone
fun greet(name :: String) -> String:
  greeting = "Hello, " + name
  ‸
  if string-length(name) > 10:
    greeting
  else:
    "Hi"
  end
end
`,
  },
  {
    slug: 'r',
    language: 'r',
    keyword: ['whi', 'while'],
    afterWord: ['repeat FAL', 'FALSE'],
    declared: ['gree', 'greeting'],
    code: `# Greets someone
greet <- function(name) {
  greeting <- paste("Hello,", name)
  ‸
  if (nchar(name) > 10) {
    return(greeting)
  }
  "Hi"
}
`,
  },
  {
    slug: 'racket',
    language: 'racket',
    keyword: ['def', 'define'],
    afterWord: ['if string-app', 'string-append'],
    declared: ['gree', 'greeting'],
    code: `#lang racket

(provide greet)

; Greets someone
(define (greet greeting)
  (let ([count 3])
    (if (> count 2)
        (string-append greeting "!")
        (‸))))
`,
  },
  {
    slug: 'raku',
    language: 'raku',
    keyword: ['whi', 'while'],
    afterWord: ['return Fal', 'False'],
    declared: ['$gree', '$greeting'],
    code: `unit module Greeter;

# Greets someone
sub greet (Str $name) is export {
    my $greeting = "Hello, $name";
    ‸
    if $name.chars > 10 {
        return $greeting;
    }
    return 'Hi';
}
`,
  },
  {
    slug: 'reasonml',
    language: 'reasonml',
    keyword: ['swi', 'switch'],
    afterWord: ['switch fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `/* Greets someone */
let greet = name => {
  let greeting = "Hello, " ++ name;
  ‸
  if (String.length(name) > 10) {
    greeting;
  } else {
    "Hi";
  };
};
`,
  },
  {
    slug: 'red',
    language: 'red',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `Red [
	description: {"Greeter" exercise}
]

; Greets someone
greet: function [name [string!]] [
	greeting: rejoin ["Hello, " name]
	‸
	if (length? name) > 10 [
		return greeting
	]
	"Hi"
]
`,
  },
  {
    slug: 'rescript',
    language: 'rescript',
    keyword: ['swi', 'switch'],
    afterWord: ['switch tru', 'true'],
    declared: ['gree', 'greeting'],
    code: `// Greets someone
let greet = name => {
  let greeting = \`Hello, \${name}\`
  ‸
  if String.length(name) > 10 {
    greeting
  } else {
    "Hi"
  }
}
`,
  },
  {
    slug: 'rexx',
    language: 'rexx',
    keyword: ['sel', 'select'],
    afterWord: ['do whi', 'while'],
    declared: ['gree', 'greeting'],
    code: `/* Greets someone */
Greet : procedure
  parse arg name
  greeting = 'Hello,' name
  ‸
  if LENGTH(name) > 10 then ; return greeting
return 'Hi'
`,
  },
  {
    slug: 'roc',
    language: 'roc',
    keyword: ['whi', 'while'],
    afterWord: ['if Bo', 'Bool'],
    declared: ['gree', 'greeting'],
    code: `module [greet]

# Greets someone
greet : Str -> Str
greet = |name| {
    greeting = "Hello, \${name}"
    ‸
    if Str.count_utf8_bytes(name) > 10 {
        greeting
    } else {
        "Hi"
    }
}
`,
  },
  {
    slug: 'ruby',
    language: 'ruby',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `# Greets someone
class Greeter
  def greet(name)
    greeting = "Hello, #{name}"
    ‸
    if name.size > 10
      greeting
    else
      :hi
    end
  end
end
`,
  },
  {
    slug: 'rust',
    language: 'rust',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `/// Greets someone
pub fn greet(name: &str) -> String {
    let greeting = format!("Hello, {name}");
    ‸
    if name.len() > 10 {
        return greeting;
    }
    "Hi".to_string()
}
`,
  },
  {
    slug: 'scala',
    language: 'scala',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `object Greeter {
  // Greets someone
  def greet(name: String): String = {
    val greeting = s"Hello, $name"
    ‸
    if (name.length > 10) greeting
    else "Hi"
  }
}
`,
  },
  {
    slug: 'scheme',
    language: 'scheme',
    keyword: ['def', 'define'],
    afterWord: ['if string-app', 'string-append'],
    declared: ['gree', 'greeting'],
    code: `(import (rnrs))

;; Greets someone
(define (greet greeting)
  (let ((count 3))
    (if (> count 2)
        (string-append greeting "!")
        (‸))))
`,
  },
  {
    slug: 'sml',
    language: 'sml',
    keyword: ['cas', 'case'],
    afterWord: ['if tru', 'true'],
    declared: ['gree', 'greeting'],
    code: `(* Greets someone *)
fun greet name =
  let
    val greeting = "Hello, " ^ name
  in
    if String.size name > 10
    then greeting
    else ‸ "Hi"
  end
`,
  },
  {
    slug: 'swift',
    language: 'swift',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `import Foundation

struct Greeter {
  // Greets someone
  func greet(_ name: String) -> String {
    let greeting = "Hello, \\(name)"
    ‸
    if name.count > 10 {
      return greeting
    }
    return "Hi"
  }
}
`,
  },
  {
    slug: 'tcl',
    language: 'tcl',
    keyword: ['whi', 'while'],
    afterWord: ['string len', 'length'],
    declared: ['$gree', 'greeting'],
    code: `# Greets someone
proc greet {name} {
    set greeting "Hello, $name"
    ‸
    if {[string length $name] > 10} {
        return $greeting
    }
    return "Hi"
}
`,
  },
  {
    slug: 'unison',
    language: 'unison',
    keyword: ['mat', 'match'],
    afterWord: ['if tru', 'true'],
    declared: ['gree', 'greeting'],
    code: `-- Greets someone
greeter.greet : Text -> Text
greeter.greet name =
  greeting = "Hello, " Text.++ name
  ‸
  if Text.size name Nat.> 10 then
    greeting
  else
    "Hi"
`,
  },
  {
    slug: 'vbnet',
    language: 'vbnet',
    keyword: ['Whi', 'While'],
    afterWord: ['Return Fal', 'False'],
    declared: ['gree', 'greeting'],
    code: `Imports System

Public Module Greeter
    ' Greets someone
    Public Function Greet(name As String) As String
        Dim greeting = "Hello, " & name
        ‸
        If name.Length > 10 Then
            Return greeting
        End If
        Return "Hi"
    End Function
End Module
`,
  },
  {
    slug: 'vimscript',
    language: 'vimscript',
    keyword: ['whi', 'while'],
    afterWord: ['if exis', 'exists'],
    declared: ['l:gree', 'l:greeting'],
    code: `" Greets someone
function! Greet(name) abort
  let l:greeting = 'Hello, ' . a:name
  ‸
  if len(a:name) > 10
    return l:greeting
  endif
  return "Hi"
endfunction
`,
  },
  {
    slug: 'vlang',
    language: 'vlang',
    keyword: ['mat', 'match'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `module main

// greet greets someone
pub fn greet(name string) string {
	greeting := 'Hello, \${name}'
	‸
	if name.len > 10 {
		return greeting
	}
	return 'Hi'
}
`,
  },
  {
    slug: 'wasm',
    language: 'wast',
    keyword: ['loc', 'local.get'],
    afterWord: ['drop loc', 'local.get'],
    declared: ['$cou', '$counter'],
    code: `(module
  (memory (export "mem") 1)
  (data (i32.const 64) "Hello")
  ;; Adds one
  (func (export "addOne") (param $counter i32) (result i32)
    (i32.add (local.get $counter) (i32.const 1))
    ‸
  )
)
`,
  },
  {
    slug: 'x86-64-assembly',
    language: 'x86-64-assembly',
    keyword: ['mo', 'mov'],
    afterWord: ['mov ra', 'rax'],
    declared: ['call gree', 'greeting'],
    code: `section .rodata
greeting: db "Hello", 0

section .text
global greet
; Greets someone
greet:
    mov rax, 10
    ‸
    lea rdi, [rel greeting]
    cmp rax, 3
    jg greet
    ret
`,
  },
  {
    slug: 'yamlscript',
    language: 'yamlscript',
    keyword: ['whe', 'when'],
    afterWord: ['if tru', 'true'],
    declared: ['gree', 'greeting'],
    code: `!YS-v0

# Greets someone
defn greet(name):
  greeting =: "Hello, $name"
  ‸
  if name.#.gt(10):
    then: greeting
    else: 'Hi'
`,
  },
  {
    slug: 'zig',
    language: 'zig',
    keyword: ['whi', 'while'],
    afterWord: ['return fal', 'false'],
    declared: ['gree', 'greeting'],
    code: `const std = @import("std");

// Greets someone
pub fn greet(name: []const u8) []const u8 {
    const greeting = "Hello";
    ‸
    if (name.len > 10) {
        return greeting;
    }
    return "Hi";
}
`,
  },
]
