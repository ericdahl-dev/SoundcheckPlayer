import { Rich } from "@/components/Rich";
import { Screenshot } from "@/components/Screenshot";
import type { Step } from "@/lib/guide";

// One step of a guide under /virtual-soundcheck: its name, its words and, when the step has one, a screenshot under
// them. A step with no `shot` shows nothing in its place.
export function GuideStep({ step }: { step: Step }) {
  return (
    <li className="step">
      <h3>{step.name}</h3>
      <p>
        <Rich text={step.text} />
      </p>
      {step.shot && <Screenshot shot={step.shot} />}
    </li>
  );
}
