/** Static output for the GitHub Pages project site. */
const config = {
  output: 'export',
  basePath: process.env.NODE_ENV === 'production' ? '/progleprot' : '',
  trailingSlash: true,
  images: { unoptimized: true },
};
export default config;
