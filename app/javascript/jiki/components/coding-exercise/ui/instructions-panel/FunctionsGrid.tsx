import { marked } from "marked";
import { useTranslations } from "@/jiki/worlds/i18n";
import type { FunctionInfo } from "@/jiki/worlds/jiki-curriculum";
import styles from "./instructions-panel.module.css";

interface FunctionsGridProps {
  functions: FunctionInfo[];
  className?: string;
}

export default function FunctionsGrid({ functions, className = "" }: FunctionsGridProps) {
  const t = useTranslations("codingExercise.instructionsPanel");
  if (functions.length === 0) {
    return null;
  }

  return (
    <div className={`${styles.functionsContainer} ${className}`}>
      <h2>{t("functionsTitle")}</h2>
      <p className={styles.functionSectionInfo}>{t("functionsIntro")}</p>
      <div className={styles.functionsList}>
        {functions.map((func, index) => (
          <div key={index} className={styles.functionCard}>
            <div className={styles.functionHeader}>
              <div className={styles.functionSignature}>{func.signature}</div>
            </div>
            <div
              className={styles.functionDescription}
              dangerouslySetInnerHTML={{
                __html: marked.parse(func.description, { async: false })
              }}
            />
            {func.examples && func.examples.length > 0 && (
              <div className={styles.functionExamples}>
                <p className={styles.functionExamplesLabel}>{t("functionsExamplesLabel")}</p>
                <div className={styles.functionExamplesList}>
                  {func.examples.map((example, idx) => (
                    <div key={idx} className={`${styles.functionExample} hljs`}>
                      {example}
                    </div>
                  ))}
                </div>
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}
