import type { Metadata, Viewport } from "next";
import { Literata, Manrope } from "next/font/google";
import "./globals.css";

const manrope = Manrope({
  variable: "--font-manrope",
  subsets: ["latin", "latin-ext"],
  weight: ["400", "500", "600", "700"],
  display: "swap",
});

const literata = Literata({
  variable: "--font-literata",
  subsets: ["latin", "latin-ext"],
  weight: ["400", "500", "600", "700"],
  display: "swap",
});

export const metadata: Metadata = {
  title: "Mali Ritam — Miran pratilac sna i hranjenja bebe",
  description:
    "Topao, naučno utemeljen pratilac sna, hranjenja, pelena i mirnog razvoja novorođenčeta, inspirisan naukom serijala Babies i smernicama pedijatara.",
  applicationName: "Mali Ritam",
  appleWebApp: {
    capable: true,
    statusBarStyle: "default",
    title: "Mali Ritam",
  },
  icons: {
    icon: [
      { url: "/icon.svg?v=2", type: "image/svg+xml" },
      { url: "/icon-192.png?v=2", sizes: "192x192", type: "image/png" },
      { url: "/icon-512.png?v=2", sizes: "512x512", type: "image/png" },
    ],
    apple: [
      {
        url: "/apple-touch-icon.png?v=2",
        sizes: "180x180",
        type: "image/png",
      },
    ],
  },
  formatDetection: {
    telephone: false,
  },
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  viewportFit: "cover",
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#FAF7F2" },
    { media: "(prefers-color-scheme: dark)", color: "#12161F" },
  ],
};

// Tiny synchronous FOUC-prevention script: resolves stored preference + 20:00–06:30 night window
const THEME_INIT_SCRIPT = `
(function() {
  try {
    var pref = localStorage.getItem("mali-ritam-theme-pref") || "auto";
    var resolved = pref;
    if (pref === "auto") {
      var now = new Date();
      var mins = now.getHours() * 60 + now.getMinutes();
      resolved = (mins >= 1200 || mins < 390) ? "dark" : "light";
    }
    var meta = document.querySelector('meta[name="color-scheme"]');
    if (meta) meta.setAttribute("content", resolved);
    document.documentElement.setAttribute("data-theme", resolved);
  } catch (e) {}
})();
`;

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="sr"
      className={`${manrope.variable} ${literata.variable} h-full antialiased`}
      suppressHydrationWarning
    >
      <head>
        <meta name="color-scheme" content="light dark" />
        <meta name="mobile-web-app-capable" content="yes" />
        <meta name="apple-mobile-web-app-capable" content="yes" />
        <meta name="apple-mobile-web-app-title" content="Mali Ritam" />
        <link
          rel="apple-touch-icon"
          sizes="180x180"
          href="/apple-touch-icon.png?v=2"
        />
        <script dangerouslySetInnerHTML={{ __html: THEME_INIT_SCRIPT }} />
      </head>
      <body className="min-h-dvh flex flex-col selection:bg-[var(--sage-soft)] selection:text-[var(--sage-text)]">
        {children}
      </body>
    </html>
  );
}
