"use client";

import { useEffect, useState } from "react";
import { useI18n } from "@/lib/i18n";

type OfferPage = Record<string, string | number> & { version: number };

const heading = { uz: "Ommaviy oferta", ru: "Публичная оферта", en: "Public offer" };
const missing = {
  uz: "Oferta matni tez orada e'lon qilinadi.",
  ru: "Текст оферты будет опубликован в ближайшее время.",
  en: "The offer text will be published soon.",
};

export default function OfertaPage() {
  const { lang } = useI18n();
  const [page, setPage] = useState<OfferPage | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Same published document the app asks clients to accept.
    fetch(`/api/proxy?path=${encodeURIComponent("/client/content/offer")}`)
      .then((r) => (r.ok ? r.json() : null))
      .then(setPage)
      .catch(() => setPage(null))
      .finally(() => setLoading(false));
  }, []);

  const pick = (field: string) => String(page?.[`${field}_${lang}`] || page?.[`${field}_uz`] || "");

  return (
    <section className="bg-white">
      <div className="container-main py-8 max-w-3xl">
        <h1 className="text-3xl sm:text-4xl font-bold text-dark">{pick("title") || heading[lang]}</h1>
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
