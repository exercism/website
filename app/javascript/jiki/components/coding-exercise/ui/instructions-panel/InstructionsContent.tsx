import { forwardRef, useEffect, useRef } from "react";
import { useTranslations } from "@/jiki/worlds/i18n";
import { marked } from "marked";
import hljs from "highlight.js/lib/core";
import setupJavascript from "highlight.js/lib/languages/javascript";
import styles from "./instructions-panel.module.css";

hljs.registerLanguage("javascript", setupJavascript);

interface InstructionsContentProps {
  instructions: string;
}

const InstructionsContent = forwardRef<HTMLDivElement, InstructionsContentProps>(function InstructionsContent(
  { instructions },
  ref
) {
  const t = useTranslations("codingExercise.instructionsPanel");
  const contentRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (contentRef.current) {
      contentRef.current.querySelectorAll("pre code").forEach((block) => {
        hljs.highlightElement(block as HTMLElement);
      });
    }
  }, [instructions]);

  return (
    <div ref={ref} className={styles.instructionsContainer}>
      <h2>{t("instructionsTitle")}</h2>
      <div
        ref={contentRef}
        className={styles.instructionsContent}
        dangerouslySetInnerHTML={{
          __html: marked.parse(instructions, { async: false })
        }}
      />
    </div>
  );
});

export default InstructionsContent;
