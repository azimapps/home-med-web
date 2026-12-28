"use client";

import { useEffect, useState } from "react";
import { useI18n } from "@/lib/i18n";

type Page = Record<string, string | number> & { version: number };

const missing = {
  uz: "Hujjat matnini ochib bo'lmadi. Birozdan keyin qayta urinib ko'ring.",
  ru: "Не удалось открыть текст документа. Попробуйте позже.",
  en: "The document could not be loaded. Please try again later.",
};

/** A legal document published on the admin page "Klinika va hujjatlar". */
export default function ContentDocument({ slug, titleKey }: { slug: "offer" | "privacy"; titleKey: string }) {
  const { lang, t } = useI18n();
  const [page, setPage] = useState<Page | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    fetch(`/api/proxy?path=${encodeURIComponent(`/client/content/${slug}`)}`)
      .then((r) => (r.ok ? r.json() : null))
      .then(setPage)
      .catch(() => setPage(null))
      .finally(() => setLoading(false));
  }, [slug]);

  const pick = (field: string) => String(page?.[`${field}_${lang}`] || page?.[`${field}_uz`] || "");

  return (
    <section className="bg-white">
      <div className="container-main py-8 max-w-3xl">
        <h1 className="text-3xl sm:text-4xl font-bold text-dark">{pick("title") || t(titleKey)}</h1>
        {loading ? (
          <div className="mt-8 space-y-3 animate-pulse">
            {[1, 2, 3, 4].map((i) => (
              <div key={i} className="h-4 bg-gray-200 rounded" />
            ))}
          </div>
        ) : page ? (
          <div className="mt-8 whitespace-pre-line text-gray-text leading-relaxed">{pick("body")}</div>
        ) : (
          <p className="mt-8 text-gray-text">{missing[lang]}</p>
        )}
      </div>
    </section>
  );
}
