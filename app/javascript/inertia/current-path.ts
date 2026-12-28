// The path of the page being rendered, such as "/de/forum". The server has no
// window, so ServerRender (inertia/server-render.tsx) sets the path of each
// page as its render starts.
let serverPathname: string | null = null

export function setServerPathname(pathname: string): void {
  serverPathname = pathname
}

export function currentPathname(): string {
  return serverPathname ?? window.location.pathname
}
