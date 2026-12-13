import { defineCollection, z } from 'astro:content';
import { glob } from 'astro/loaders';

const link = z.object({
  label: z.string().min(1),
  href: z.string().refine(value => /^#[a-z][a-z0-9-]*$/.test(value) ||
    /^\/(?:[a-z][a-z0-9-]*\/)*(?:#[a-z][a-z0-9-]*)?$/.test(value) || /^https:\/\/[^\s]+$/.test(value)),
});

const site = defineCollection({
  loader: glob({ base: './src/content/site', pattern: '*.md' }),
  schema: z.object({
    title: z.string(),
    description: z.string(),
    navigation: z.array(link),
    explore: z.array(link),
    hero: z.object({
      label: z.string(),
      lead: z.string(),
      posterWord: z.literal('waiting.'),
      statement: z.string(),
      intro: z.string(),
    }),
    ide: z.object({
      label: z.string().min(1),
      title: z.string().min(1),
      tagline: z.string().min(1),
      summary: z.string().min(1),
      availability: z.string().min(1),
      releases: link,
      repository: link,
      capabilities: z.array(z.object({
        title: z.string().min(1),
        description: z.string().min(1),
      })).length(3),
      screenshot: z.object({
        src: z.string().startsWith('/ide/media/'),
        width: z.number().int().positive(),
        height: z.number().int().positive(),
        alt: z.string().min(1),
        caption: z.string().min(1),
        source: link,
      }),
    }),
    example: z.object({
      heading: z.tuple([z.string(), z.string()]),
      summary: z.string(),
      compiler: z.string(),
      liveView: z.string(),
      language: link,
      liveViewDocs: link,
      source: link,
      scene: link,
    }),
    start: z.object({
      title: z.string(),
      intro: z.string(),
      package: link,
      license: link,
    }),
    footer: z.object({
      publisher: link,
      source: link,
    }),
  }),
});

const slug = z.string().regex(/^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$/);
const path = z.string().regex(/^[A-Za-z0-9_.-]+(?:\/[A-Za-z0-9_.-]+)*$/)
  .refine(value => value.split('/').every(part => !part.startsWith('.')));
const digest = z.string().regex(/^[a-f0-9]{64}$/);
const engine = z.enum(['Linux 4.0.4', 'Linux 4.7.0']);
const example = z.object({
  group: z.enum(['foundations', 'state', 'layout']),
  source: path,
  sourceSha256: digest,
  scene: path,
  sceneSha256: digest,
  installed: z.enum(['counter', 'checkout']),
  proof: z.object({
    report: path,
    revision: z.string().regex(/^[a-f0-9]{40}$/),
    engines: z.array(engine).min(1).max(2).refine(items => new Set(items).size === items.length),
    qualification: z.string().min(1),
  }),
  capture: z.object({
    path,
    sha256: digest,
    engine,
    alt: z.string().min(1),
    caption: z.string().min(1),
  }).optional(),
});
const articles = defineCollection({
  loader: glob({
    base: './src/content/articles',
    pattern: '**/*.md',
    generateId: ({ entry }) => entry,
  }),
  schema: z.object({
    section: z.enum(['docs', 'api', 'examples']),
    slug,
    order: z.number().int().nonnegative(),
    title: z.string().min(1),
    description: z.string().min(1),
    sources: z.array(path).min(1),
    snippets: z.array(z.object({
      id: slug,
      title: z.string().min(1),
      note: z.string().min(1),
      path,
      from: z.number().int().positive(),
      to: z.number().int().positive(),
      sha256: digest,
      lang: z.enum(['gogo', 'text']),
    })).default([]),
    example: example.optional(),
  }).refine(article => Boolean(article.example) === (article.section === 'examples' && article.slug !== 'index'), {
    message: 'Only example tutorial pages require native scene metadata',
    path: ['example'],
  }),
});

const demos = defineCollection({
  loader: glob({ base: './src/content/demos', pattern: '*.md' }),
  schema: z.object({
    title: z.string().min(1),
    description: z.string().min(1),
    platform: z.enum(['Desktop', 'Browser + desktop']),
    capabilities: z.array(z.string().min(1)).min(1),
    source: link,
    launch: link,
    poster: z.object({
      src: z.string().startsWith('/'),
      width: z.number().int().positive(),
      height: z.number().int().positive(),
      alt: z.string().min(1),
      caption: z.string().min(1),
    }),
  }),
});

export const collections = { site, articles, demos };
