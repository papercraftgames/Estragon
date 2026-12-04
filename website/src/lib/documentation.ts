import { getCollection, type CollectionEntry } from 'astro:content';
import { readExcerpt, readRepositoryFile, sourceURL } from './documentation-source';

export type Article = CollectionEntry<'articles'>;
export const sections = { docs: 'Guides', api: 'API reference' };

export function articleURL({ data: { section, slug } }: Article) {
  return slug === 'index' ? `/${section}/` : `/${section}/${slug}/`;
}

export async function getArticles() {
  const articles = (await getCollection('articles')).sort((a, b) =>
    a.data.section.localeCompare(b.data.section) || a.data.order - b.data.order);
  const routes = new Set<string>();
  const positions = new Set<string>();
  for (const article of articles) {
    const { section, slug, order, sources, snippets } = article.data;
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
  }
  for (const section of Object.keys(sections)) {
    if (!routes.has(`/${section}/`)) throw new Error(`Missing ${section} index`);
  }
  return articles;
}

export function reviewedSources(article: Article) {
  return article.data.sources.map(path => ({ path, url: sourceURL(path) }));
}
