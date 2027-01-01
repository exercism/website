import moveIcon from "@/jiki/icons/move.svg?url";

// Jiki serves these from its own static files. This is the one the editor draws here.
const ASSETS: Record<string, string> = {
  "icons/move.svg": moveIcon
};

export function staticAsset(path: string): string {
  return ASSETS[path] ?? `/static/${path}`;
}
