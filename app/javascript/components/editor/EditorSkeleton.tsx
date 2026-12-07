import React from 'react'
import { GraphicalIcon } from '../common/GraphicalIcon'
import { PANELS_MIN_WIDTH, PHONE_LAYOUT_QUERY } from './layout'
import type { Props } from './Props'

// The server renders this in place of the editor, and the browser shows it
// until the editor's JavaScript has loaded (see pages/Tracks/Exercises/Edit).
// It uses the editor's own class names, so editor.css lays it out at the
// editor's sizes, and the editor replaces it without anything moving.
//
// The server can't tell a phone from a desktop, so this renders both layouts,
// and the style below shows the one that PHONE_LAYOUT_QUERY picks, as
// Editor.tsx does with useMediaQuery.
export function EditorSkeleton({
  track,
  exercise,
  defaultFiles,
  defaultSettings,
}: Pick<
  Props,
  'track' | 'exercise' | 'defaultFiles' | 'defaultSettings'
>): JSX.Element {
  const code = (
    <CodeSkeleton files={defaultFiles} tabSize={defaultSettings.tabSize} />
  )

  return (
    <div aria-hidden="true" inert>
      <style>{`
        .c-editor-skeleton-layout.--phone { display: none; }
        @media ${PHONE_LAYOUT_QUERY} {
          .c-editor-skeleton-layout.--desktop { display: none; }
          .c-editor-skeleton-layout.--phone { display: block; }
        }
      `}</style>

      <div className="c-editor-skeleton-layout --desktop">
        <div className="c-editor-skeleton c-skeleton-loader">
          <HeaderSkeleton track={track} exercise={exercise} />
          <div className="c-split-pane">
            <div className="--split-lhs">
              {code}
              <footer className="lhs-footer">
                <span className="skeleton-box --help" />
                <span className="skeleton-box --run-tests" />
                <span className="skeleton-box --submit" />
              </footer>
            </div>
            <div className="--split-divider" />
            <div className="--split-rhs" style={{ minWidth: PANELS_MIN_WIDTH }}>
              <div className="tabs">
                {[157, 103, 119, 140].map((width) => (
                  <span
                    key={width}
                    className="skeleton-box tag"
                    style={{ width }}
                  />
                ))}
              </div>
              <div className="--panel">
                <span className="skeleton-box line --heading" />
                {[100, 96, 98, 64].map((width) => (
                  <span
                    key={width}
                    className="skeleton-box line"
                    style={{ width: `${width}%` }}
                  />
                ))}
                <span className="skeleton-box line --heading" />
                {[100, 92, 72].map((width) => (
                  <span
                    key={width}
                    className="skeleton-box line"
                    style={{ width: `${width}%` }}
                  />
                ))}
              </div>
            </div>
          </div>
        </div>
      </div>

      <div className="c-editor-skeleton-layout --phone">
        <div className="c-editor-skeleton c-skeleton-loader --phone">
          <HeaderSkeleton track={track} exercise={exercise} phone />
          <div className="c-split-pane --phone">
            <div className="--split-lhs">{code}</div>
            {/* The sheet of panels, lowered to its status bar (EditorSheet).
                Its height is the status bar's, so it needs none of the
                editor's offsets. */}
            <div className="c-editor-sheet --split-rhs" style={{ top: 'auto' }}>
              <div className="--handle">
                <div className="--peek">
                  <span className="--grabber" />
                  <div className="--peek-row">
                    <div className="c-editor-sheet-status">
                      <span className="skeleton-box circle --icon" />
                      <span className="skeleton-box line" />
                    </div>
                    <span className="skeleton-box --button" />
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  )
}

function HeaderSkeleton({
  track,
  exercise,
  phone = false,
}: Pick<Props, 'track' | 'exercise'> & { phone?: boolean }) {
  return (
    <div className="header">
      {/* On phones the back link is just its arrow (see Header.Back) */}
      <span className="close-btn">
        <GraphicalIcon icon="arrow-left" />
        {phone ? null : <span className="skeleton-box line" />}
      </span>
      {/* The editor's Title, with each piece of text as a bar */}
      <div className="title">
        <div className="track">
          <span className="skeleton-ink">{track.title}</span>
        </div>
        <div className="divider">/</div>
        <div className="exercise">
          <span className="skeleton-ink">{exercise.title}</span>
        </div>
      </div>
      <div className="options">
        <span className="settings-btn">
          <GraphicalIcon icon="settings" />
        </span>
        <span className="more-btn">
          <GraphicalIcon icon="more-horizontal" />
        </span>
      </div>
    </div>
  )
}

// The first file's code, as CodeMirror lays it out (FileEditorCodeMirror),
// with a bar in place of each line's text. The text is there in transparent
// ink, so it wraps just as the editor will.
function CodeSkeleton({
  files,
  tabSize = 2,
}: {
  files: Props['defaultFiles']
  tabSize?: number
}) {
  const lines = (files[0]?.content ?? '')
    .split('\n')
    // More lines than a screen shows
    .slice(0, 80)
    .map((line) => line.replace(/\t/g, ' '.repeat(tabSize)))

  return (
    <div className="c-iteration-pane">
      <div className="tabs">
        {files.map((file, index) => (
          <div
            key={file.filename}
            className={index === 0 ? 'c-tab selected' : 'c-tab'}
          >
            <span className="skeleton-ink">{file.filename}</span>
          </div>
        ))}
      </div>
      <div className="--lines">
        {lines.map((line, index) => {
          const indent = line.slice(0, line.length - line.trimStart().length)
          const text = line.trim()

          return (
            <div key={index} className="--line">
              <div className="--number">{index + 1}</div>
              <div className="--text">
                {indent}
                {text ? <span>{text}</span> : null}
              </div>
            </div>
          )
        })}
      </div>
    </div>
  )
}
