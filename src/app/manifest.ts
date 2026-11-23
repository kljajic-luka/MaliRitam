import type { MetadataRoute } from "next";

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: "Mali Ritam — Miran pratilac sna i hranjenja bebe",
    short_name: "Mali Ritam",
    description:
      "Topao, naučno utemeljen pratilac sna, hranjenja i pelena za novorođenče i mirne noći u 3 ujutru.",
    start_url: "/",
    scope: "/",
    display: "standalone",
    orientation: "portrait",
    background_color: "#F5EFE6",
    theme_color: "#5B7F6E",
    lang: "sr",
    categories: ["health", "lifestyle", "parenting"],
    icons: [
      {
        src: "/apple-touch-icon.png?v=2",
        sizes: "180x180",
        type: "image/png",
        purpose: "any",
      },
      {
        src: "/icon-192.png?v=2",
        sizes: "192x192",
        type: "image/png",
        purpose: "any",
      },
      {
        src: "/icon-512.png?v=2",
        sizes: "512x512",
        type: "image/png",
        purpose: "any",
      },
      {
        src: "/icon-512.png?v=2",
        sizes: "512x512",
        type: "image/png",
        purpose: "maskable",
      },
      {
        src: "/icon.svg?v=2",
        sizes: "any",
        type: "image/svg+xml",
      },
    ],
  };
}
