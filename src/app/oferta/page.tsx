import type { Metadata } from "next";
import ContentDocument from "@/components/ContentDocument";

export const metadata: Metadata = { title: "Ommaviy oferta — HomeMed" };

export default function OfertaPage() {
  return <ContentDocument slug="offer" titleKey="footer.terms" />;
}
