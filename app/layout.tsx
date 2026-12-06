import type { Metadata } from 'next';
import './globals.css';
export const metadata: Metadata = { title: 'FlightOn | Delay Protection', description: 'Blockchain parametric flight delay insurance prototype' };
export default function RootLayout({ children }: Readonly<{children: React.ReactNode}>) {return <html lang="en"><body>{children}</body></html>}
