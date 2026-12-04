import { defineCollection, z } from 'astro:content';
import { glob } from 'astro/loaders';

const link = z.object({
  label: z.string().min(1),
  href: z.string().refine(value => /^#[a-z][a-z0-9-]*$/.test(value) || /^https:\/\/[^\s]+$/.test(value)),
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

export const collections = { site };
