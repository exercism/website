// Read the projects, languages and starting code from the worlds playground
// server, which stands in for the engine while the editor is being built.

import type { TaskConfig } from "@exercism/worlds";

export interface ProjectInfo {
  slug: string;
  world: string;
  title: string;
  functions: string[];
  tasks: TaskConfig[];
  tick?: number;
  instructions: string;
}

export interface LanguageInfo {
  slug: string;
  title: string;
  main: string;
  host: "browser" | "engine";
  // Whether the engine can run the code on this machine as well as via Docker.
  local: boolean;
}

export interface Catalog {
  projects: ProjectInfo[];
  languages: LanguageInfo[];
}

export interface LibraryFile {
  file: string;
  content: string;
}

export interface ProjectFiles {
  starter: string;
  example: string;
  library: LibraryFile;
}

export function fetchCatalog(engineUrl: string): Promise<Catalog> {
  return getJSON<Catalog>(`${engineUrl}/api/catalog`);
}

export function fetchProjectFiles(engineUrl: string, project: string, language: string): Promise<ProjectFiles> {
  const query = new URLSearchParams({ project, language });
  return getJSON<ProjectFiles>(`${engineUrl}/api/project?${query}`);
}

export async function getJSON<T>(url: string, options?: RequestInit): Promise<T> {
  const response = await fetch(url, options);
  if (!response.ok) {
    throw new Error((await response.text()) || response.statusText);
  }
  return response.json();
}
