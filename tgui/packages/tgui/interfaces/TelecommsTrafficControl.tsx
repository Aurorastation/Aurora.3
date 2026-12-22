import { useEffect, useState } from 'react';
import {
  Box,
  Button,
  Dropdown,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
  TextArea,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend, useLocalState } from '../backend';
import { Window } from '../layouts';
import { ntslExample } from './NtslScriptReference';

type Script = {
  source: string;
  revision: number;
};

type Server = Script & {
  ref: string;
  id: string;
  online: BooleanLike;
  enabled: BooleanLike;
  error: string | null;
  frequencies: number[];
};

type Preview = {
  passed: BooleanLike;
  frequency: number;
  source: string;
  content: string;
  broadcasts: number;
};

type Feedback = {
  server: string;
  kind: 'error' | 'success' | 'test';
  message: string;
  preview?: Preview;
};

type Data = {
  authorized: BooleanLike;
  network: string;
  servers: Server[];
  feedback?: Feedback;
};

export function TelecommsTrafficControl() {
  const { data } = useBackend<Data>();

  return (
    <Window width={780} height={720}>
      <Window.Content scrollable>
        {data.authorized ? (
          <TrafficControl />
        ) : (
          <NoticeBox danger>Telecommunications access required.</NoticeBox>
        )}
      </Window.Content>
    </Window>
  );
}

function TrafficControl() {
  const { act, data } = useBackend<Data>();
  const { network, servers, feedback } = data;
  const [networkDraft, setNetworkDraft] = useState<string | null>(null);
  const [serverRef, setServerRef] = useLocalState('serverRef', '');
  const [showNetworkSettings, setShowNetworkSettings] = useState(false);
  const selected =
    servers.find((server) => server.ref === serverRef) ?? servers[0];

  const scan = (name = networkDraft ?? network) => {
    act('scan', { network: name });
    setNetworkDraft(null);
  };

  return (
    <Stack align="start">
      <Stack.Item basis="13rem">
        <Section title="Radio servers">
          {servers.length ? (
            <Stack vertical>
              {servers.map((server) => (
                <Stack.Item key={server.ref}>
                  <Button
                    fluid
                    icon={server.online ? 'server' : 'power-off'}
                    selected={selected?.ref === server.ref}
                    tooltip={
                      !server.online
                        ? 'Offline'
                        : server.enabled
                          ? 'Script on'
                          : 'Script off'
                    }
                    onClick={() => setServerRef(server.ref)}
                  >
                    {server.id}
                  </Button>
                </Stack.Item>
              ))}
            </Stack>
          ) : (
            <Box color="label">No servers found.</Box>
          )}
        </Section>
        <Section title="Network">
          <Box mb={1}>{network}</Box>
          <Stack vertical>
            <Stack.Item>
              <Button fluid icon="search" onClick={() => scan(network)}>
                Scan for servers
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button
                fluid
                icon="cog"
                selected={showNetworkSettings}
                onClick={() => setShowNetworkSettings(!showNetworkSettings)}
              >
                Change network
              </Button>
            </Stack.Item>
            {showNetworkSettings && (
              <>
                <Stack.Item>
                  <Input
                    fluid
                    maxLength={15}
                    placeholder="Network name"
                    value={networkDraft ?? network}
                    onChange={setNetworkDraft}
                    onEnter={() => {
                      if ((networkDraft ?? network).trim()) scan();
                    }}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    fluid
                    disabled={!(networkDraft ?? network).trim()}
                    onClick={() => scan()}
                  >
                    Scan this network
                  </Button>
                </Stack.Item>
              </>
            )}
          </Stack>
        </Section>
      </Stack.Item>
      <Stack.Item grow minWidth={0}>
        {selected ? (
          <ScriptEditor
            key={selected.ref}
            server={selected}
            feedback={feedback?.server === selected.ref ? feedback : undefined}
          />
        ) : (
          <NoticeBox>
            Scan for servers to choose which radio traffic to manage.
          </NoticeBox>
        )}
      </Stack.Item>
    </Stack>
  );
}

function ScriptEditor({
  server,
  feedback,
}: {
  server: Server;
  feedback?: Feedback;
}) {
  const { act } = useBackend<Data>();
  const [draft, setDraft] = useLocalState<Script | null>(
    'ntsl-draft-' + server.ref,
    null,
  );
  const [sample, setSample] = useState('Radio check.');
  const [testFrequency, setTestFrequency] = useState<number | null>(null);
  const [showScriptOptions, setShowScriptOptions] = useState(false);
  const matchesSaved = draft?.source === server.source;
  useEffect(() => {
    if (matchesSaved) setDraft(null);
  }, [matchesSaved, setDraft]);

  const script = draft && !matchesSaved ? draft : server;
  const dirty = !!draft && !matchesSaved;
  const stale = dirty && script.revision !== server.revision;
  const frequency =
    testFrequency !== null && server.frequencies.includes(testFrequency)
      ? testFrequency
      : server.frequencies[0];
  const parameters = {
    source: script.source,
    revision: script.revision,
    server: server.ref,
  };
  const updateDraft = (source: string) => {
    setDraft({ source, revision: script.revision });
  };

  return (
    <Stack vertical>
      <Stack.Item>
        <Section title={server.id}>
          <Stack align="center">
            <Stack.Item grow>
              <Box
                bold
                fontSize={1.3}
                color={server.enabled && server.online ? 'good' : 'label'}
              >
                {!server.online
                  ? 'Server offline'
                  : server.enabled
                    ? 'Radio script is on'
                    : 'Radio script is off'}
              </Box>
              <Box mt={0.5}>
                {!server.online
                  ? server.enabled
                    ? 'The saved script will run when the server comes back online.'
                    : 'The server is offline and its script is off.'
                  : !server.source
                    ? 'Save a script before turning it on.'
                    : server.enabled
                      ? dirty
                        ? 'Live radio is still using the last saved version.'
                        : 'The saved script is running on incoming radio messages.'
                      : 'Incoming messages pass through unchanged.'}
              </Box>
            </Stack.Item>
            <Stack.Item>
              <Button
                color={server.enabled ? 'average' : 'good'}
                icon={server.enabled ? 'pause' : 'play'}
                disabled={!server.source}
                onClick={() =>
                  act('set_enabled', {
                    server: server.ref,
                    revision: server.revision,
                    enabled: !server.enabled,
                  })
                }
              >
                {server.enabled
                  ? 'Turn script off'
                  : dirty
                    ? 'Turn on saved script'
                    : 'Turn script on'}
              </Button>
            </Stack.Item>
          </Stack>
          {!!server.error && (
            <Box mt={1}>
              <NoticeBox danger>Script error: {server.error}</NoticeBox>
            </Box>
          )}
        </Section>
      </Stack.Item>
      {feedback?.kind === 'error' && (
        <Stack.Item>
          <NoticeBox danger>{feedback.message}</NoticeBox>
        </Stack.Item>
      )}
      {feedback?.kind === 'success' && (
        <Stack.Item>
          <NoticeBox success>{feedback.message}</NoticeBox>
        </Stack.Item>
      )}
      <Stack.Item>
        <Section title="Script editor">
          {stale && (
            <NoticeBox danger>
              The saved script changed while you were editing.
            </NoticeBox>
          )}
          <Stack align="center" mb={1}>
            <Stack.Item grow>
              <Box color="label">
                {dirty
                  ? 'Unsaved draft'
                  : server.source
                    ? 'Saved script'
                    : 'No saved script'}
              </Box>
            </Stack.Item>
            <Stack.Item>
              <Button icon="book" onClick={() => act('open_reference')}>
                Script reference
              </Button>
            </Stack.Item>
          </Stack>
          <TextArea
            fluid
            height="12rem"
            maxLength={8192}
            monospace
            placeholder={ntslExample}
            value={script.source}
            onChange={updateDraft}
          />
          <Stack mt={1}>
            <Stack.Item>
              <Button
                color="good"
                icon="floppy-disk"
                disabled={!dirty || stale || !script.source}
                onClick={() => act('save', parameters)}
              >
                Save script
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="rotate-left"
                disabled={!dirty}
                onClick={() => setDraft(null)}
              >
                Discard changes
              </Button>
            </Stack.Item>
            <Stack.Item grow />
            <Stack.Item>
              <Button
                icon="ellipsis-h"
                selected={showScriptOptions}
                onClick={() => setShowScriptOptions(!showScriptOptions)}
              >
                Script options
              </Button>
            </Stack.Item>
          </Stack>
          {showScriptOptions && (
            <Stack mt={1} justify="end">
              <Stack.Item>
                <Button.Confirm
                  icon="eraser"
                  onClick={() => act('clear_memory', { server: server.ref })}
                >
                  Clear script memory
                </Button.Confirm>
              </Stack.Item>
              <Stack.Item>
                <Button.Confirm
                  icon="trash"
                  color="bad"
                  disabled={!server.source}
                  onClick={() => {
                    setDraft(null);
                    act('save', {
                      server: server.ref,
                      revision: server.revision,
                      source: '',
                    });
                  }}
                >
                  Remove saved script
                </Button.Confirm>
              </Stack.Item>
            </Stack>
          )}
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Section title="Try a sample message">
          <Stack align="center">
            <Stack.Item>
              <Dropdown
                options={server.frequencies.map((value) => ({
                  displayText: formatFrequency(value),
                  value: String(value),
                }))}
                selected={String(frequency)}
                displayText={formatFrequency(frequency)}
                onSelected={(value) => setTestFrequency(Number(value))}
              />
            </Stack.Item>
            <Stack.Item grow>
              <Input
                fluid
                maxLength={4095}
                placeholder="Sample radio message"
                value={sample}
                onChange={setSample}
              />
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="play"
                disabled={!script.source || !sample.length}
                onClick={() =>
                  act('test', { ...parameters, message: sample, frequency })
                }
              >
                Preview message
              </Button>
            </Stack.Item>
          </Stack>
          <Box color="label" mt={1}>
            Preview uses the text in the editor. It leaves live radio and script
            memory untouched.
          </Box>
          {feedback?.kind === 'test' && feedback.preview && (
            <TestResult preview={feedback.preview} />
          )}
        </Section>
      </Stack.Item>
    </Stack>
  );
}

function formatFrequency(frequency: number) {
  return (frequency / 10).toFixed(1) + ' MHz';
}

function TestResult({ preview }: { preview: Preview }) {
  return (
    <LabeledList>
      <LabeledList.Item
        label="Result"
        color={preview.passed ? 'good' : 'average'}
      >
        {preview.passed ? 'Passed' : 'Filtered'}
      </LabeledList.Item>
      <LabeledList.Item label="Frequency">
        {formatFrequency(preview.frequency)}
      </LabeledList.Item>
      <LabeledList.Item label="Source">{preview.source}</LabeledList.Item>
      <LabeledList.Item label="Message after script">
        {preview.content}
      </LabeledList.Item>
      {!!preview.broadcasts && (
        <LabeledList.Item label="Additional broadcasts">
          {preview.broadcasts}
        </LabeledList.Item>
      )}
    </LabeledList>
  );
}
