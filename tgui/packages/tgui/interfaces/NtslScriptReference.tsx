import { useRef, useState } from 'react';
import {
  Box,
  Button,
  LabeledList,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

export type NtslReferenceData = {
  channels: Record<string, number>;
  languages: Record<string, { name: string; assignable: BooleanLike }>;
};

const tabs = [
  'Signal',
  'Channels',
  'Languages',
  'Functions',
  'Examples',
] as const;

const signalFields = [
  [
    'content',
    'Text',
    'The message. Replace it, add a prefix, or set it to an empty string to drop the transmission.',
  ],
  [
    'frequency',
    'Number',
    'The receive frequency as an integer. Common arrives as 1459. Assign another frequency to change where this message goes.',
  ],
  [
    'source',
    'Text',
    'The displayed sender name. Use one line of up to 63 characters.',
  ],
  ['job', 'Text', 'The job title. Use one line of up to 63 characters.'],
  [
    'language',
    'Text',
    'The message language. Use an assignable value from the Languages tab to change it.',
  ],
  [
    'pass',
    'Boolean',
    'Whether to forward the message. Assign false to block it.',
  ],
];

const samples = [
  {
    name: 'Prefix Common messages',
    note: 'Select 145.9 MHz in the preview to see this change.',
    code: [
      'if signal.frequency == channels.common {',
      '    signal.content = "[Relay] " + signal.content;',
      '}',
    ].join('\n'),
  },
  {
    name: 'Filter an exact message',
    note: 'Preview the text test only to see it blocked.',
    code: [
      'if signal.content == "test only" {',
      '    signal.pass = false;',
      '}',
    ].join('\n'),
  },
  {
    name: 'Send a copy to Engineering',
    note: 'The original still passes. The preview counts the extra transmission.',
    code: [
      'if signal.frequency == channels.common {',
      '    broadcast(#{',
      '        content: signal.content,',
      '        frequency: channels.engineering,',
      '        source: signal.source,',
      '    });',
      '}',
    ].join('\n'),
  },
  {
    name: 'Count messages on this server',
    note: 'Each live message updates the count. Previews read the saved count without advancing it.',
    code: [
      'let count = memory_get("messages");',
      'if count == () { count = 0; }',
      'count += 1;',
      'memory_set("messages", count);',
      'signal.content = "#" + count.to_string() + " " + signal.content;',
    ].join('\n'),
  },
];

export const ntslExample = samples[0].code;

export function NtslScriptReference() {
  const { data } = useBackend<{ reference?: NtslReferenceData }>();
  const { reference } = data;
  const [tab, setTab] = useState<(typeof tabs)[number]>('Signal');

  return (
    <Window title="NTSL Script Reference" width={650} height={610}>
      <Window.Content scrollable>
        <Tabs fluid>
          {tabs.map((option) => (
            <Tabs.Tab
              key={option}
              selected={option === tab}
              onClick={() => setTab(option)}
            >
              {option}
            </Tabs.Tab>
          ))}
        </Tabs>
        <Section mt={1}>
          {tab === 'Signal' && (
            <>
              <Box mb={1}>
                Each incoming message starts a new script run. These six fields
                describe that message and can all be edited.
              </Box>
              <LabeledList>
                {signalFields.map(([field, type, description]) => (
                  <LabeledList.Item
                    key={field}
                    label={<code>signal.{field}</code>}
                  >
                    <Box bold>{type}</Box>
                    {description}
                  </LabeledList.Item>
                ))}
              </LabeledList>
            </>
          )}
          {tab === 'Channels' && (
            <>
              <Box mb={1}>
                Choose a channel below or an odd public frequency from 1441 to
                1489. Scripts skip all other channels. An invalid destination
                cancels all changes and extra messages for that run.
              </Box>
              {reference ? (
                <LabeledList>
                  {Object.entries(reference.channels).map(
                    ([name, frequency]) => (
                      <LabeledList.Item
                        key={name}
                        label={<code>channels.{name}</code>}
                      >
                        <code>{frequency}</code> ({(frequency / 10).toFixed(1)}{' '}
                        MHz)
                      </LabeledList.Item>
                    ),
                  )}
                </LabeledList>
              ) : (
                <Box>
                  Channel values are unavailable. Reopen the console to load the
                  reference from this server.
                </Box>
              )}
            </>
          )}
          {tab === 'Languages' && (
            <>
              <Box mb={1}>
                Compare with <code>signal.language</code>. Languages marked “Can
                assign” can also be used to change or create a transmission.
              </Box>
              {reference ? (
                <LabeledList>
                  {Object.entries(reference.languages).map(
                    ([key, language]) => (
                      <LabeledList.Item
                        key={key}
                        label={<code>languages.{key}</code>}
                      >
                        {language.name}{' '}
                        <Box inline color="label">
                          ·{' '}
                          {language.assignable ? 'Can assign' : 'Compare only'}
                        </Box>
                      </LabeledList.Item>
                    ),
                  )}
                </LabeledList>
              ) : (
                <Box>
                  Language values are unavailable. Reopen the console to load
                  the reference from this server.
                </Box>
              )}
            </>
          )}
          {tab === 'Functions' && <RuntimeFunctions />}
          {tab === 'Examples' && (
            <Stack vertical>
              <Stack.Item>
                <Box color="label">
                  Select an example, then press Ctrl+C to copy it into your
                  editor.
                </Box>
              </Stack.Item>
              {samples.map((sample) => (
                <Stack.Item key={sample.name}>
                  <ReferenceExample {...sample} />
                </Stack.Item>
              ))}
            </Stack>
          )}
        </Section>
      </Window.Content>
    </Window>
  );
}

function ReferenceExample({ name, note, code }: (typeof samples)[number]) {
  const codeField = useRef<HTMLTextAreaElement>(null);

  return (
    <Section
      title={name}
      buttons={
        <Button
          icon="i-cursor"
          onClick={() => {
            codeField.current?.focus();
            codeField.current?.select();
          }}
        >
          Select code
        </Button>
      }
    >
      <Box color="label" mb={1}>
        {note}
      </Box>
      <textarea
        aria-label={name}
        className="TextArea TextArea--monospace"
        readOnly
        ref={codeField}
        rows={code.split('\n').length}
        style={{
          width: '100%',
          boxSizing: 'border-box',
          resize: 'none',
          userSelect: 'text',
          overflowY: 'hidden',
          color: 'inherit',
          background: 'rgba(0, 0, 0, 0.35)',
        }}
        value={code}
      />
    </Section>
  );
}

function RuntimeFunctions() {
  return (
    <>
      <LabeledList>
        <LabeledList.Item label={<code>broadcast(#{'{…}'})</code>}>
          Sends an extra radio message. Provide text <code>content</code>.
          Optional fields are <code>frequency</code> (Common by default),{' '}
          <code>source</code> (the server’s ID), <code>job</code> (Device), and{' '}
          <code>language</code> (Ceti Basic). You can send up to four extra
          messages per run.
        </LabeledList.Item>
        <LabeledList.Item label={<code>memory_get(key)</code>}>
          Reads a value saved on this server. A missing key returns{' '}
          <code>()</code>.
        </LabeledList.Item>
        <LabeledList.Item label={<code>memory_set(key, value)</code>}>
          Saves a value between transmissions. Use <code>()</code> to erase a
          key. Keys are text, up to 64 bytes each, with up to 64 keys and 8 KiB
          of total memory.
        </LabeledList.Item>
        <LabeledList.Item label="Match text">
          Use <code>text.contains("word")</code>,{' '}
          <code>text.starts_with("word")</code> or{' '}
          <code>text.ends_with("word")</code>. Matches are case-sensitive.
        </LabeledList.Item>
        <LabeledList.Item label="Format text">
          <code>text.to_lower()</code>, <code>text.to_upper()</code> and{' '}
          <code>text.trim()</code> return a new string. Use{' '}
          <code>text.len()</code> to count characters and{' '}
          <code>value.to_string()</code> for numbers and booleans.
        </LabeledList.Item>
        <LabeledList.Item label={<code>PI</code>}>
          The mathematical constant π.
        </LabeledList.Item>
        <LabeledList.Item label={<code>E</code>}>
          Euler’s number.
        </LabeledList.Item>
      </LabeledList>
      <Box mt={2}>
        Use Rhai syntax: <code>let</code> creates a variable, <code>if</code>{' '}
        makes a decision,
        <code> fn</code> defines a function, and <code>#{'{…}'}</code> creates a
        map. Scripts can use arithmetic, logic, iteration and the helpers above.
        Each script can have up to 8 KiB of source, 32 functions and 128
        variables. Each transmission allows 4,000 operations. A failed run
        leaves the original message and server memory intact.
      </Box>
    </>
  );
}
