import { useState } from 'react';
import { Box, Button, Icon, Stack } from 'tgui-core/components';
import { useBackend, useLocalState } from '../backend';
import { Window } from '../layouts';
import { sanitizePaperText } from '../sanitize';

type LoreEntry = {
  title?: string;
  body: string;
};

type LoreConsoleData = {
  entries: LoreEntry[];
};

const formatIndex = (index: number) => String(index).padStart(2, '0');

const formatHexSegment = (value: number) =>
  (value >>> 0).toString(16).toUpperCase().padStart(8, '0').slice(0, 4);

const deriveTerminalId = (seed: string) => {
  let hashA = 0x811c9dc5;
  let hashB = 0x9e3779b9;
  for (let i = 0; i < seed.length; i++) {
    const code = seed.charCodeAt(i);
    hashA = Math.imul(hashA ^ code, 0x01000193);
    hashB = Math.imul(hashB ^ (code + i), 0x85ebca6b);
  }
  const seg1 = formatHexSegment(hashA);
  const seg2 = formatHexSegment(hashA >>> 16 ^ hashB);
  const seg3 = formatHexSegment(hashB >>> 12);
  return `ID ${seg1}-${seg2}-${seg3}`;
};

export const LoreConsole = () => {
  const { config, data } = useBackend<LoreConsoleData>();
  const { entries = [] } = data;
  const [currentPage, setCurrentPage] = useLocalState('currentPage', 0);
  const [fallbackSeed] = useState(() =>
    Math.floor(Math.random() * 0xffffffff).toString(16),
  );
  const terminalId = deriveTerminalId(config?.window?.key || fallbackSeed);

  const safePage = entries.length
    ? Math.max(0, Math.min(currentPage, entries.length - 1))
    : 0;
  const entry = entries[safePage];

  return (
    <Window width={740} height={700} theme="amberpos">
      <Window.Content className="LoreConsole">
        <Stack fill vertical className="LoreConsole__bezel">
          <Stack.Item>
            <div className="LoreConsole__header">
              <div className="LoreConsole__brand">
                <span className="LoreConsole__led" />
                <span>SYS // ARCHIVE TERMINAL</span>
              </div>
              <div className="LoreConsole__counter">
                {entries.length > 0
                  ? `REC ${formatIndex(safePage + 1)} / ${formatIndex(entries.length)}`
                  : 'NO RECORDS'}
              </div>
            </div>
          </Stack.Item>

          {entries.length > 1 && (
            <Stack.Item>
              <div className="LoreConsole__directory">
                {entries.map((item, index) => (
                  <Button
                    key={`${index}-${item.title || 'entry'}`}
                    className={
                      index === safePage
                        ? 'LoreConsole__tab LoreConsole__tab--active'
                        : 'LoreConsole__tab'
                    }
                    selected={index === safePage}
                    onClick={() => setCurrentPage(index)}
                  >
                    <span className="LoreConsole__tabIndex">
                      [{formatIndex(index + 1)}]
                    </span>{' '}
                    <span>{item.title || `RECORD ${formatIndex(index + 1)}`}</span>
                  </Button>
                ))}
              </div>
            </Stack.Item>
          )}

          <Stack.Item grow className="LoreConsole__screenFrame">
            <div className="LoreConsole__screen">
              {entry ? (
                <>
                  {entry.title && (
                    <div className="LoreConsole__titleBar">
                      <div className="LoreConsole__titleMeta">
                        &gt; FILE_ID // {formatIndex(safePage + 1)}
                      </div>
                      <h1 className="LoreConsole__titleText">{entry.title}</h1>
                    </div>
                  )}
                  <Box
                    className="LoreConsole__entryText"
                    /* biome-ignore lint/security/noDangerouslySetInnerHtml: Is sanitized by DOMPurify. */
                    dangerouslySetInnerHTML={{
                      __html: sanitizePaperText(entry.body),
                    }}
                  />
                </>
              ) : (
                <div className="LoreConsole__empty">
                  <div>&gt; NO ARCHIVE RECORDS LOADED</div>
                  <div className="LoreConsole__emptySub">
                    STANDING BY FOR DATA INPUT
                    <span className="LoreConsole__cursor">_</span>
                  </div>
                </div>
              )}
            </div>
          </Stack.Item>

          <Stack.Item>
            <div className="LoreConsole__footer">
              <div className="LoreConsole__status">
                <span>{terminalId}</span>
                <span className="LoreConsole__statusSep">::</span>
                <span>{entry ? 'BUFFER READY' : 'BUFFER EMPTY'}</span>
              </div>

              {entries.length > 1 && (
                <div className="LoreConsole__deck">
                  <Button
                    className="LoreConsole__navButton"
                    disabled={safePage <= 0}
                    onClick={() => setCurrentPage(safePage - 1)}
                  >
                    <Icon name="caret-left" /> PREV
                  </Button>
                  <span className="LoreConsole__deckReadout">
                    {formatIndex(safePage + 1)}/{formatIndex(entries.length)}
                  </span>
                  <Button
                    className="LoreConsole__navButton"
                    disabled={safePage >= entries.length - 1}
                    onClick={() => setCurrentPage(safePage + 1)}
                  >
                    NEXT <Icon name="caret-right" />
                  </Button>
                </div>
              )}
            </div>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
