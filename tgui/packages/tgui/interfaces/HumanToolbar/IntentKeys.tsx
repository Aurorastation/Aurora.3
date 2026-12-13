import type { MouseEvent } from 'react';
import { Button } from 'tgui-core/components';
import { HudIcon } from './HudIcon';

export const allIntents = ['help', 'disarm', 'grab', 'harm'] as const;
export type Intent = (typeof allIntents)[number];

type Props = {
  choices: readonly Intent[];
  active: string;
  onSelect: (intent: Intent, event: MouseEvent<HTMLElement>) => void;
};

export function IntentKeys({ choices, active, onSelect }: Props) {
  return (
    <div className="HumanToolbar__intents" role="group" aria-label="Action intent">
      {choices.map((intent) => (
        <Button
          key={intent}
          {...{ role: 'button' }}
          color="transparent"
          compact
          selected={active === intent}
          aria-pressed={active === intent}
          data-intent={intent}
          onClick={(event) => onSelect(intent, event)}
        >
          <HudIcon name={intent} />
          {intent}
        </Button>
      ))}
    </div>
  );
}
