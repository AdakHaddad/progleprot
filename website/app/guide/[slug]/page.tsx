import { DocsApp } from '../../../components/docs-app';
import { guides } from '../../../lib/guides';
export const dynamicParams = false;
export function generateStaticParams() { return guides.map(g => ({ slug: g.slug })); }
export default async function GuidePage({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  return <DocsApp slug={slug} />;
}
