"use client";

import { useTranslations } from "@/jiki/worlds/i18n";
import type { ProjectInfo } from "@/jiki/worlds/catalog";
import type { WorldsRunner } from "@/jiki/worlds/run";
import CodingExerciseContent from "./CodingExerciseContent";
import { useExerciseLoader } from "./hooks/useExerciseLoader";
import styles from "./CodingExercise.module.css";
import "./codemirror.css";

interface CodingExerciseProps {
  project: ProjectInfo;
  runner: WorldsRunner;
}

export default function CodingExercise({ project, runner }: CodingExerciseProps) {
  const t = useTranslations("codingExercise");
  const { orchestrator, isLoading, loadError } = useExerciseLoader({ project, runner });

  // Error state
  if (loadError) {
    return (
      <div className={styles.stateScreen}>
        <div className={styles.errorText}>{t("loadError", { error: loadError })}</div>
      </div>
    );
  }

  if (isLoading) {
    return null;
  }

  // At this point, orchestrator is guaranteed to be set
  return <CodingExerciseContent orchestrator={orchestrator!} />;
}
