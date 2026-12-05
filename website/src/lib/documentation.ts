import { getCollection, type CollectionEntry } from 'astro:content';
import { examplesRevision, readExcerpt, readRepositoryFile, revision, sourceURL } from './documentation-source';
import { inspectExample, readCapture } from './native-example';

export type Article = CollectionEntry<'articles'>;
export const sections = { docs: 'Guides', api: 'API reference', examples: 'Examples' };

export function articleRevision(article: Article) {
  return article.data.section === 'examples' ? examplesRevision : revision;
}

export function articleURL({ data: { section, slug } }: Article) {
  return slug === 'index' ? `/${section}/` : `/${section}/${slug}/`;
}

export async function getArticles() {
  const articles = (await getCollection('articles')).sort((a, b) =>
    a.data.section.localeCompare(b.data.section) || a.data.order - b.data.order);
  const routes = new Set<string>();
  const positions = new Set<string>();
  for (const article of articles) {
    const { section, slug, order, sources, snippets, example } = article.data;
    const route = articleURL(article);
    const position = `${section}/${order}`;
    if (routes.has(route) || positions.has(position) || (slug === 'index') !== (order === 0)) {
      throw new Error(`Duplicate route/order or invalid index: ${route} at order ${order}`);
    }
    routes.add(route);
    positions.add(position);

    if (new Set(sources).size !== sources.length ||
        new Set(snippets.map(snippet => snippet.id)).size !== snippets.length) {
      throw new Error(`Duplicate source path or excerpt ID: ${route}`);
    }
    for (const source of sources) readRepositoryFile(source);
    for (const snippet of snippets) readExcerpt(snippet);
    if (example) {
      inspectExample(example);
      if (example.capture) readCapture(example.capture);
      if (!snippets.some(snippet => snippet.path === example.source) || snippets.some(snippet => snippet.id === 'full-source')) {
        throw new Error(`Example excerpts must include the scene's Gogo source and reserve full-source: ${route}`);
      }
    }
  }
  for (const section of Object.keys(sections)) {
    if (!routes.has(`/${section}/`)) throw new Error(`Missing ${section} index`);
  }
  return articles;
}

export function reviewedSources(article: Article) {
  return article.data.sources.map(path => ({ path, url: sourceURL(path, undefined, articleRevision(article)) }));
}
