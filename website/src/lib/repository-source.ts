function section(source: string, start: string, end: string) {
  const lines = source.split(/\r?\n/);
  const first = lines.indexOf(start);
  const last = lines.findIndex((line, index) => index > first && line === end);
  if (first < 0 || last < 0) throw new Error(`Update the homepage excerpt boundaries for "${start}".`);
  return lines.slice(first, last).join('\n').trimEnd();
}

export function counterExcerpts(source: string) {
  return {
    imports: section(source, 'extends Node2D', '@bindable var count: int = 0'),
    state: section(source, '@bindable var count: int = 0', 'var ui: Node:'),
    view: section(source, 'func build_view() -> Element:', 'func increment() -> void:'),
    handlers: section(source, 'func increment() -> void:', 'func write_proof() -> void:'),
  };
}

export function installationExamples(readme: string) {
  const gettingStarted = section(readme, '## Get started', '## Authoring and Live View');
  const command = gettingStarted.match(/```sh\r?\n([^\r\n]+)\r?\n```/)?.[1];
  const pluginSettings = gettingStarted.match(/```ini\r?\n([\s\S]+?)\r?\n```/)?.[1];
  if (!command || !pluginSettings) throw new Error('Missing installation examples in the repository README.');
  return { command, pluginSettings };
}
