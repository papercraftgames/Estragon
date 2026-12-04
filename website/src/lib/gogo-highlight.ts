import { createHighlighter, type LanguageRegistration } from 'shiki';

// Add the Gogo annotation and GGX tag scopes used by the Counter excerpts.
const gogo: LanguageRegistration = {
  name: 'gogo',
  scopeName: 'source.gogo',
  repository: {},
  embeddedLangs: ['gdscript'],
  patterns: [
    { match: '@bindable\\b', name: 'keyword.other.annotation.gogo' },
    {
      begin: '(</?)([A-Z]\\w*)(?=[\\s/>])',
      beginCaptures: {
        1: { name: 'punctuation.definition.tag.begin.ggx' },
        2: { name: 'entity.name.tag.ggx' },
      },
      end: '/?>',
      endCaptures: { 0: { name: 'punctuation.definition.tag.end.ggx' } },
      patterns: [
        { match: '[A-Za-z_]\\w*(?=\\s*=)', name: 'entity.other.attribute-name.ggx' },
        {
          begin: '{',
          end: '}',
          beginCaptures: { 0: { name: 'punctuation.section.embedded.begin.ggx' } },
          endCaptures: { 0: { name: 'punctuation.section.embedded.end.ggx' } },
          patterns: [{ include: 'source.gdscript' }],
        },
        { include: 'source.gdscript' },
      ],
    },
    { include: 'source.gdscript' },
  ],
};

const highlighter = createHighlighter({
  langs: ['gdscript', gogo],
  themes: ['github-light'],
});

export async function highlightExcerpt(code: string, name: string) {
  return (await highlighter).codeToHtml(code, {
    lang: 'gogo',
    theme: 'github-light',
    // Keep small code tokens above 4.5:1 on the gray code panel.
    colorReplacements: { '#d73a49': '#ac2733', '#22863a': '#1d6830' },
    transformers: [{
      pre(node) {
        node.properties['data-excerpt'] = name;
        delete node.properties.style;
      },
    }],
  });
}
