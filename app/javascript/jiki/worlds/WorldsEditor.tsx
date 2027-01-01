// A stand-alone page for Jiki's editor: choose a worlds project and a
// language, then write, run and play the code as in Jiki.

import React, { useEffect, useState } from "react";
import CodingExercise from "../components/coding-exercise/CodingExercise";
import { saveCodeMirrorContent } from "../components/coding-exercise/lib/localStorage";
import { fetchCatalog, fetchProjectFiles, type Catalog, type ProjectInfo } from "./catalog";
import { exerciseSlug } from "./exercise";
import type { RunMode } from "./run";
import { worlds } from "@exercism/worlds";
import "../app/globals.css";
import styles from "./WorldsEditor.module.css";

const SELECTION_KEY = "exercism-worlds:selection";
const MODE_KEY = "exercism-worlds:mode";

export default function WorldsEditor({ engineUrl }: { engineUrl: string }) {
  const [catalog, setCatalog] = useState<Catalog | null>(null);
  const [problem, setProblem] = useState<string | null>(null);
  const [selection, setSelection] = useState(readSelection);
  const [mode, setMode] = useState<RunMode>(() => (localStorage.getItem(MODE_KEY) === "docker" ? "docker" : "local"));
  // Bumped to start the editor again, such as after loading the example solution.
  const [version, setVersion] = useState(0);

  useEffect(() => {
    fetchCatalog(engineUrl)
      .then(setCatalog)
      .catch((error: Error) =>
        setProblem(
          `This page couldn't reach the worlds playground at ${engineUrl} (${error.message}). Start it with "npm start" in your checkout of exercism/worlds.`
        )
      );
  }, [engineUrl]);

  if (problem) {
    return <p className={styles.problem}>{problem}</p>;
  }
  if (!catalog) {
    return null;
  }

  const project = catalog.projects.find((candidate) => candidate.slug === selection.project) ?? catalog.projects[0];
  const language = catalog.languages.find((candidate) => candidate.slug === selection.language) ?? catalog.languages[0];
  // A language that only runs via Docker keeps the choice for the others.
  const runMode: RunMode = language.local ? mode : "docker";

  const select = (changes: Partial<typeof selection>) => {
    const next = { project: project.slug, language: language.slug, ...changes };
    localStorage.setItem(SELECTION_KEY, JSON.stringify(next));
    setSelection(next);
  };

  const chooseMode = (chosen: RunMode) => {
    localStorage.setItem(MODE_KEY, chosen);
    setMode(chosen);
  };

  const loadExample = async () => {
    const files = await fetchProjectFiles(engineUrl, project.slug, language.slug);
    saveCodeMirrorContent(exerciseSlug(project, language), files.example, []);
    setVersion((current) => current + 1);
  };

  return (
    <div className={styles.page}>
      <div className={styles.toolbar}>
        <select
          className={styles.select}
          aria-label="Project"
          value={project.slug}
          onChange={(event) => select({ project: event.target.value })}
        >
          {groupByWorld(catalog.projects).map(([world, projects]) => (
            <optgroup key={world} label={worlds[world].title}>
              {projects.map((candidate) => (
                <option key={candidate.slug} value={candidate.slug}>
                  {worlds[world].title}: {candidate.title}
                </option>
              ))}
            </optgroup>
          ))}
        </select>
        <select
          className={styles.select}
          aria-label="Language"
          value={language.slug}
          onChange={(event) => select({ language: event.target.value })}
        >
          {catalog.languages.map((candidate) => (
            <option key={candidate.slug} value={candidate.slug}>
              {candidate.title}
            </option>
          ))}
        </select>
        {language.host === "engine" ? (
          <div className={styles.modes} role="group" aria-label="Where the code runs">
            <button
              className={`ui-btn ui-btn-xs ${runMode === "local" ? "ui-btn-primary" : "ui-btn-tertiary"}`}
              disabled={!language.local}
              title={language.local ? "" : `${language.title} only runs via Docker.`}
              onClick={() => chooseMode("local")}
            >
              Run locally
            </button>
            <button
              className={`ui-btn ui-btn-xs ${runMode === "docker" ? "ui-btn-primary" : "ui-btn-tertiary"}`}
              onClick={() => chooseMode("docker")}
            >
              Run via Docker
            </button>
          </div>
        ) : (
          <span className={styles.note}>Runs in the page</span>
        )}
        <button className="ui-btn ui-btn-xs ui-btn-secondary" onClick={() => void loadExample()}>
          Load the example solution
        </button>
      </div>
      <div className={styles.editor}>
        <CodingExercise
          key={`${project.slug}-${language.slug}-${runMode}-${version}`}
          project={project}
          runner={{ engineUrl, language, mode: runMode }}
        />
      </div>
    </div>
  );
}

// Start on JavaScript, which runs in the page and needs no test runner.
function readSelection(): { project?: string; language?: string } {
  try {
    return { language: "javascript", ...JSON.parse(localStorage.getItem(SELECTION_KEY) ?? "{}") };
  } catch {
    return { language: "javascript" };
  }
}

function groupByWorld(projects: ProjectInfo[]): [string, ProjectInfo[]][] {
  const groups = new Map<string, ProjectInfo[]>();
  for (const project of projects) {
    groups.set(project.world, [...(groups.get(project.world) ?? []), project]);
  }
  return [...groups];
}
