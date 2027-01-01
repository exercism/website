import React from "react";
import { PanelHeader } from "../components/coding-exercise/ui/PanelHeader";
import type { LibraryFile } from "./catalog";
import styles from "./LibraryPanel.module.css";

// Show the world's library file for the language, which says how the code calls each of the world's functions.
export default function LibraryPanel({ library }: { library: LibraryFile }) {
  return (
    <div>
      <PanelHeader
        title={library.file}
        description="Your code can use everything in this file. It shows how your language spells each of the world's functions."
      />
      <pre className={styles.code}>{library.content}</pre>
    </div>
  );
}
