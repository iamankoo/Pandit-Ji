import { PolicyPage } from "@/components/policy-page";
import { PRIVACY_POINTS } from "@/lib/policy";

export default function PrivacyPage() {
  return <PolicyPage title="legal.privacy" points={PRIVACY_POINTS} />;
}
