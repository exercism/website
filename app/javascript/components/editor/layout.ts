// The editor's layout, shared by the editor and EditorSkeleton, which stands
// in for it while its JavaScript loads.

// Phones get the code full screen with the panels in a sheet below it. That
// covers narrow screens, and phones on their side, which are wide but short.
// Tablets and desktops keep the side-by-side split.
export const PHONE_LAYOUT_QUERY =
  '(max-width: 767px), (max-height: 500px) and (pointer: coarse)'

// Below this the right-hand panels stop being usable. The binding constraint
// is the feedback panel: its illustration is a fixed 110px plus a 48px margin
// and doesn't shrink, so the prose beside it gets `width - 209px`. 400 keeps
// that column around 190px; much less and it wraps to a couple of words a
// line.
export const PANELS_MIN_WIDTH = 400
