// Stand in for next-intl's useTranslations, with Jiki's English messages.
// Jiki's messages use {name} for a value and <tag>text</tag> for markup.

import React, { Fragment, type ReactNode } from "react";
import messages from "../messages.json";

type Values = Record<string, string | number>;
type RichValues = Record<string, string | number | ((chunks: ReactNode) => ReactNode)>;

export interface Translator {
  (key: string, values?: Values): string;
  rich: (key: string, values?: RichValues) => ReactNode;
}

const translators = new Map<string, Translator>();

// Give each namespace one translator, so it is stable across renders, as next-intl's is.
export function useTranslations(namespace: string): Translator {
  if (!translators.has(namespace)) {
    translators.set(namespace, createTranslator(namespace));
  }
  return translators.get(namespace)!;
}

function createTranslator(namespace: string): Translator {
  const lookup = (key: string): string => {
    const found = `${namespace}.${key}`
      .split(".")
      .reduce<unknown>((node, part) => (node as Record<string, unknown> | undefined)?.[part], messages);
    return typeof found === "string" ? found : `${namespace}.${key}`;
  };

  const t = ((key: string, values: Values = {}) =>
    lookup(key).replace(/\{(\w+)\}/g, (match, name: string) =>
      name in values ? String(values[name]) : match
    )) as Translator;

  t.rich = (key, values = {}) => {
    const plain = Object.fromEntries(Object.entries(values).filter(([, value]) => typeof value !== "function"));
    return renderTags(t(key, plain as Values), values);
  };

  return t;
}

// Split the text into plain text and tags, and render each tag with the function of its name.
function renderTags(text: string, values: RichValues): ReactNode {
  return Array.from(text.matchAll(/([^<]*)(?:<(\w+)>([\s\S]*?)<\/\2>)?/g)).map(([, before, tag, chunks], index) => {
    const render = tag ? values[tag] : undefined;
    return (
      <Fragment key={index}>
        {before}
        {typeof render === "function" ? render(chunks) : chunks}
      </Fragment>
    );
  });
}
