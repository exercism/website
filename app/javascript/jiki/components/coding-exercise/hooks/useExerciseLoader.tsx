import { useEffect, useRef, useState } from "react";
import { useTranslations } from "@/jiki/worlds/i18n";
import { loadLanguage } from "@/components/misc/CodeMirror/languages";
import { fetchProjectFiles, type ProjectInfo } from "@/jiki/worlds/catalog";
import { buildExercise } from "@/jiki/worlds/exercise";
import type { WorldsRunner } from "@/jiki/worlds/run";
import Orchestrator from "../lib/Orchestrator";
import { setEditorMessages } from "../lib/i18n/editorMessages";

interface UseExerciseLoaderProps {
  project: ProjectInfo;
  runner: WorldsRunner;
}

export function useExerciseLoader({ project, runner }: UseExerciseLoaderProps) {
  const orchestratorRef = useRef<Orchestrator | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [loadError, setLoadError] = useState<string | null>(null);

  const t = useTranslations("codingExercise");

  // Seed the plain-.ts editor/test-runner message registry with the active-locale
  // translator so CodeMirror extensions and scenario runners resolve their strings
  // in-locale (they run outside any React/async context). See lib/i18n/editorMessages.ts.
  setEditorMessages((key, values) => t(key, values));

  useEffect(() => {
    const loadExercise = async () => {
      try {
        const language = runner.language;

        // Load the starting code and the editor's language in parallel. The
        // language has to be loaded before the editor draws the code.
        const [files] = await Promise.all([
          fetchProjectFiles(runner.engineUrl, project.slug, language.slug),
          loadLanguage(language.slug)
        ]);
        const exercise = buildExercise(project, language, files);

        orchestratorRef.current = new Orchestrator({
          exercise,
          language: language.slug,
          context: { type: "lesson", slug: exercise.slug },
          runner,
          // The header shows the level's title under the exercise's. Here it shows the world's.
          levelTitle: exercise.world.title,
          isCompleted: false
        });
        setIsLoading(false);
      } catch (error) {
        setLoadError(error instanceof Error ? error.message : t("unknownError"));
        setIsLoading(false);
      }
    };

    void loadExercise();

    // Cleanup function to destroy orchestrator when component unmounts
    return () => {
      if (orchestratorRef.current) {
        orchestratorRef.current.destroy();
        orchestratorRef.current = null;
      }
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  return {
    orchestrator: orchestratorRef.current,
    isLoading,
    loadError
  };
}
