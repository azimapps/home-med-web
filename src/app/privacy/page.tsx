import type { Metadata } from "next";
import ContentDocument from "@/components/ContentDocument";

export const metadata: Metadata = { title: "Maxfiylik siyosati — HomeMed" };

export default function PrivacyPage() {
  return <ContentDocument slug="privacy" titleKey="footer.privacy" />;
}
