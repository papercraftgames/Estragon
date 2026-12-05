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
const articles = defineCollection({
  loader: glob({
    base: './src/content/articles',
    pattern: '**/*.md',
    generateId: ({ entry }) => entry,
  }),
  schema: z.object({
    section: z.enum(['docs', 'api']),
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
      sha256: z.string().regex(/^[a-f0-9]{64}$/),
      lang: z.enum(['gogo', 'text']),
    })).default([]),
  }),
});

export const collections = { site, articles };
