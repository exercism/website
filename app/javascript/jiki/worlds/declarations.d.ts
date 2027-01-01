// Vite gives the URL of a file imported with ?url, such as the worlds' web worker.
declare module "*?url" {
  const url: string;
  export default url;
}
