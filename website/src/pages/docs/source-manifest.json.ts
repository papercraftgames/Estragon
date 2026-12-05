import { articleRevision, articleURL, getArticles, reviewedSources } from '../../lib/documentation';
import { revision, sourceURL } from '../../lib/documentation-source';
import { exampleManifest } from '../../lib/native-example';

export async function GET() {
  const articles = await getArticles();
  const pages = articles.map(article => ({
    route: articleURL(article),
    revision: articleRevision(article),
    sources: reviewedSources(article),
    snippets: article.data.snippets.map(({ id, path, from, to, sha256 }) => ({
      id, path, from, to, sha256, url: sourceURL(path, { from, to }, articleRevision(article)),
    })),
    ...(article.data.example ? { example: exampleManifest(article.data.example, article.data.slug) } : {}),
  }));
  return new Response(JSON.stringify({ revision, pages }, null, 2) + '\n', {
    headers: { 'Content-Type': 'application/json' },
  });
}
