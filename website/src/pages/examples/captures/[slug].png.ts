import type { APIRoute } from 'astro';
import { getArticles } from '../../../lib/documentation';
import { readCapture, type NativeExample } from '../../../lib/native-example';

export async function getStaticPaths() {
  return (await getArticles()).flatMap(({ data }) => {
    const capture = data.example?.capture;
    return capture ? [{ params: { slug: data.slug }, props: { capture } }] : [];
  });
}

export const GET: APIRoute<{ capture: NonNullable<NativeExample['capture']> }> = ({ props }) => {
  const { png } = readCapture(props.capture);
  return new Response(new Uint8Array(png), { headers: { 'Content-Type': 'image/png' } });
};
