import type { Metadata } from 'next';
import '@fontsource/ibm-plex-sans/latin-400.css';
import '@fontsource/ibm-plex-sans/latin-500.css';
import '@fontsource/ibm-plex-sans/latin-600.css';
import '@fontsource/ibm-plex-sans/latin-700.css';
import './globals.css';

export const metadata: Metadata = {
  title: 'Protocol Discovery + Emulator | Documentation',
  description: 'Interactive documentation, firmware lessons and hardware guides for the Tiny Tapeout protocol emulator.',
};
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en"><body>{children}</body></html>;
}
