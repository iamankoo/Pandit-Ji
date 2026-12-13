import { PolicyPage } from "@/components/policy-page";
import { TERMS_POINTS } from "@/lib/policy";

export default function LegalPage() {
  return <PolicyPage title="legal.terms" points={TERMS_POINTS} />;
}
