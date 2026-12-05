import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

export const revision = '1438d6e6e0ab023d853316f1085a6fda7891a088';
export const examplesRevision = 'a9ec4e8d2c76de81eae5eba68648d94f250e31d4';
export const repository = 'https://github.com/papercraftgames/Estragon';

export interface Excerpt {
  path: string;
  from: number;
  to: number;
  sha256: string;
}

export function readRepositoryFile(path: string) {
  if (!/^(?:README\.md|gogo\.config\.json|packages\/estragon\/README\.md|docs\/(?:evidence\/)?[A-Z_0-9]+\.md|tests\/responsive\/Recipes\.gogo|(?:addons\/estragon|examples)\/[A-Za-z0-9_/.-]+\.(?:gogo|gd|tscn))$/.test(path) ||
      path.split('/').some(part => part.startsWith('.'))) {
    throw new Error(`Unexpected documentation source: ${path}`);
  }
  // Both Astro and the artifact check run from the website package.
  return readFileSync(resolve(process.cwd(), '..', path), 'utf8');
}

export function readExcerpt({ path, from, to, sha256 }: Excerpt) {
  const lines = readRepositoryFile(path).replace(/\r\n/g, '\n').split('\n');
  if (!Number.isInteger(from) || !Number.isInteger(to) || from < 1 || to < from || to > lines.length) {
    throw new Error(`Invalid source range: ${path}:${from}-${to}`);
  }
  const excerpt = lines.slice(from - 1, to).join('\n');
  if (createHash('sha256').update(excerpt).digest('hex') !== sha256) {
    throw new Error(`Documentation excerpt changed: ${path}:${from}-${to}. Review its explanation and refresh the range and digest.`);
  }
  return excerpt;
}

export function sourceURL(path: string, range?: { from: number; to: number }, ref = revision) {
  return `${repository}/blob/${ref}/${path}${range ? `#L${range.from}-L${range.to}` : ''}`;
}
