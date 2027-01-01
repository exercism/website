import { useEffect, useRef, useState } from "react";
import { useTranslations } from "@/jiki/worlds/i18n";
import { PageTabs } from "@/jiki/components/ui-kit/PageTabs/PageTabs";
import type { PageTabsProps } from "@/jiki/components/ui-kit/PageTabs/types";
import ChevronRightIcon from "@/jiki/icons/chevron-right.svg";
import HamburgerIcon from "@/jiki/icons/hamburger.svg";
import LogIcon from "@/jiki/icons/log.svg";
import FunctionsIcon from "@/jiki/icons/functions.svg";
import LibraryPanel from "@/jiki/worlds/LibraryPanel";
import FunctionsView from "./ui/FunctionsView";
import { InstructionsPanel } from "./ui/instructions-panel";
import TasksView from "./ui/TasksView";
import LogPanel from "./ui/LogPanel";
import type Orchestrator from "./lib/Orchestrator";
import { useOrchestratorStore } from "./lib/Orchestrator";
import styles from "./CodingExercise.module.css";

interface RHSProps {
  orchestrator: Orchestrator;
}

export function RHS({ orchestrator }: RHSProps) {
  const t = useTranslations("codingExercise.rhs");
  const [activeTab, setActiveTab] = useState("instructions");
  const { levelTitle } = useOrchestratorStore(orchestrator);
  const logTabDisabled = orchestrator.getExercise().disableLogTab === true;

  // Define tabs data for PageTabs
  const tabs = [
    {
      id: "instructions",
      label: t("tabInstructions"),
      icon: <HamburgerIcon width={18} height={18} className={styles.tabIcon} />
    },
    ...(logTabDisabled
      ? []
      : [
          {
            id: "log",
            label: t("tabLog"),
            icon: <LogIcon width={18} height={18} className={styles.tabIcon} />
          }
        ]),
    {
      id: "library",
      label: "Library",
      icon: <FunctionsIcon width={18} height={18} className={styles.tabIcon} />
    }
  ];

  // Function to render content based on active tab
  const renderTabContent = () => {
    const exercise = orchestrator.getExercise();
    switch (activeTab) {
      case "instructions":
        return (
          <InstructionsPanel
            instructions={orchestrator.getExerciseInstructions()}
            functions={exercise.functions}
            exerciseTitle={exercise.title}
            exerciseSlug={exercise.slug}
            levelTitle={levelTitle}
            isChallenge={orchestrator.isChallenge()}
          />
        );
      case "tasks":
        return <TasksView tasks={orchestrator.getExercise().tasks} orchestrator={orchestrator} />;
      case "functions":
        return <FunctionsView functions={orchestrator.getExercise().functions} />;
      case "log":
        return <LogPanel />;
      case "library":
        return <LibraryPanel library={exercise.library} />;
      default:
        return (
          <InstructionsPanel
            instructions={orchestrator.getExerciseInstructions()}
            functions={exercise.functions}
            exerciseTitle={exercise.title}
            exerciseSlug={exercise.slug}
            levelTitle={levelTitle}
            isChallenge={orchestrator.isChallenge()}
          />
        );
    }
  };

  return (
    <div className={styles.rightColumn}>
      <div className={styles.rhsToolbar}>
        <ScrollableTabs tabs={tabs} activeTabId={activeTab} onTabChange={setActiveTab} />
      </div>
      <div className={styles.rhsContent}>{renderTabContent()}</div>
    </div>
  );
}

function ScrollableTabs(props: PageTabsProps) {
  const scrollRef = useRef<HTMLDivElement>(null);
  const [canScrollStart, setCanScrollStart] = useState(false);
  const [canScrollEnd, setCanScrollEnd] = useState(false);

  useEffect(() => {
    const el = scrollRef.current;
    if (!el) return;

    const update = () => {
      setCanScrollStart(el.scrollLeft > 0);
      setCanScrollEnd(el.scrollLeft + el.clientWidth < el.scrollWidth - 1);
    };

    update();
    el.addEventListener("scroll", update, { passive: true });
    const ro = new ResizeObserver(update);
    ro.observe(el);
    return () => {
      el.removeEventListener("scroll", update);
      ro.disconnect();
    };
  }, []);

  const outerClasses = [
    styles.tabsOuter,
    canScrollStart ? styles.canScrollStart : "",
    canScrollEnd ? styles.canScrollEnd : ""
  ]
    .filter(Boolean)
    .join(" ");

  return (
    <div className={outerClasses}>
      <div ref={scrollRef} className={styles.tabsScroll}>
        <PageTabs {...props} className={styles.tabsPageTabs} />
      </div>
      <div className={`${styles.tabsFade} ${styles.tabsFadeStart}`} aria-hidden="true">
        <ChevronRightIcon style={{ transform: "rotate(180deg)" }} />
      </div>
      <div className={`${styles.tabsFade} ${styles.tabsFadeEnd}`} aria-hidden="true">
        <ChevronRightIcon />
      </div>
    </div>
  );
}
