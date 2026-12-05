import { articleURL, getArticles, reviewedSources } from '../../lib/documentation';
import { revision, sourceURL } from '../../lib/documentation-source';

export async function GET() {
  const articles = await getArticles();
  const pages = articles.map(article => ({
    route: articleURL(article),
    sources: reviewedSources(article),
    snippets: article.data.snippets.map(({ id, path, from, to, sha256 }) => ({
      id, path, from, to, sha256, url: sourceURL(path, { from, to }),
    })),
  }));
  return new Response(JSON.stringify({ revision, pages }, null, 2) + '\n', {
    headers: { 'Content-Type': 'application/json' },
  });
}
