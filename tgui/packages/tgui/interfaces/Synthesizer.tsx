import { type ChangeEvent, useEffect, useMemo, useRef, useState } from 'react';
import {
  Box,
  Button,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  buildMidiTimeline,
  encodeMidiChunk,
  type ParsedMidi,
  parseMidi,
} from '../utils/midi';

type SynthesizerData = {
  playback: {
    playing: BooleanLike;
    autorepeat: BooleanLike;
    wait: BooleanLike;
  };
  basic_options: {
    cur_instrument: string;
    volume: number;
    bpm: number;
    transposition: number;
    octave_range: { min: number; max: number };
  };
  advanced_options: {
    all_environments: string[];
    selected_environment: string;
    apply_echo: BooleanLike;
    can_use_custom: BooleanLike;
  };
  sustain: {
    linear_decay_active: BooleanLike;
    sustain_timer: number;
    soft_coeff: number;
  };
  show: {
    playback: BooleanLike;
    custom_env_options: BooleanLike;
    env_settings: BooleanLike;
  };
  status: {
    channels: number;
    events: number;
    max_channels: number;
    max_events: number;
  };
  midi: {
    loaded: BooleanLike;
    name: string;
    note_count: number;
    duration_ms: number;
    max_events: number;
    max_duration_ms: number;
    speed: number;
    cooldown_remaining_ds: number;
  };
};

type StagedMidi = {
  fileName: string;
  parsed: ParsedMidi;
  enabledTracks: number[];
  includeDrums: boolean;
  transposeOctaves: number;
};

const MIDI_CHUNK_SIZE = 350;
const MAX_MIDI_FILE_BYTES = 1024 * 1024; // 1MB

function formatDuration(ms: number): string {
  const totalSec = Math.max(0, Math.round(ms / 1000));
  const mins = Math.floor(totalSec / 60);
  const secs = totalSec % 60;
  return `${mins}:${secs.toString().padStart(2, '0')}`;
}

export const Synthesizer = (props) => {
  const { act, data } = useBackend<SynthesizerData>();
  const {
    playback,
    basic_options,
    advanced_options,
    sustain,
    show,
    status,
    midi,
  } = data;

  const fileInputRef = useRef<HTMLInputElement>(null);
  const cooldownEndRef = useRef(0);
  const [stagedMidi, setStagedMidi] = useState<StagedMidi | null>(null);
  const [parseError, setParseError] = useState<string | null>(null);
  const [importProgress, setImportProgress] = useState<{
    sent: number;
    total: number;
  } | null>(null);

  useEffect(() => {
    cooldownEndRef.current =
      midi.cooldown_remaining_ds > 0
        ? Date.now() + midi.cooldown_remaining_ds * 100
        : 0;
  }, [midi.cooldown_remaining_ds]);

  const handleOpenMidiPicker = () => {
    if (midi.cooldown_remaining_ds > 0 && Date.now() < cooldownEndRef.current) {
      act('midi_cooldown_warn');
      return;
    }
    fileInputRef.current?.click();
  };

  const timeline = useMemo(() => {
    if (!stagedMidi) {
      return null;
    }
    return buildMidiTimeline(stagedMidi.parsed, {
      enabledTrackIndices: stagedMidi.enabledTracks,
      includeDrums: stagedMidi.includeDrums,
      transposeSemitones: stagedMidi.transposeOctaves * 12,
      maxEvents: midi.max_events,
      maxDurationMs: midi.max_duration_ms,
    });
  }, [stagedMidi, midi.max_events, midi.max_duration_ms]);

  const handleFileChange = async (event: ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    event.target.value = '';
    if (!file) {
      return;
    }

    if (file.size > MAX_MIDI_FILE_BYTES) {
      setParseError('MIDI file is too large (max allowed size is 1MB).');
      setStagedMidi(null);
      return;
    }
    setParseError(null);
    try {
      const buffer = await file.arrayBuffer();
      const parsed = parseMidi(buffer);
      if (parsed.notes.length === 0) {
        setParseError('Selected MIDI file contains no playable notes.');
        setStagedMidi(null);
        return;
      }
      const melodicTracks = parsed.tracks
        .filter((t) => t.noteCount > 0 && !t.onlyDrums)
        .map((t) => t.index);
      const fallbackTracks = parsed.tracks
        .filter((t) => t.noteCount > 0)
        .map((t) => t.index);
      setStagedMidi({
        fileName: file.name,
        parsed,
        enabledTracks:
          melodicTracks.length > 0 ? melodicTracks : fallbackTracks,
        includeDrums: melodicTracks.length === 0,
        transposeOctaves: 0,
      });
    } catch (err) {
      setParseError(
        err instanceof Error ? err.message : 'Failed to parse MIDI file.',
      );
      setStagedMidi(null);
    }
  };

  const handleConfirmMidi = async () => {
    if (!stagedMidi || !timeline || timeline.events.length === 0) {
      return;
    }
    const events = timeline.events;
    const totalChunks = Math.max(1, Math.ceil(events.length / MIDI_CHUNK_SIZE));
    const session = `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
    setImportProgress({ sent: 0, total: totalChunks });

    for (let index = 0; index < totalChunks; index++) {
      const chunk = encodeMidiChunk(
        events,
        index * MIDI_CHUNK_SIZE,
        MIDI_CHUNK_SIZE,
      );
      act('import_midi', {
        session,
        index,
        total: totalChunks,
        name: stagedMidi.fileName,
        data: chunk,
      });
      setImportProgress({ sent: index + 1, total: totalChunks });
      if (index + 1 < totalChunks) {
        await new Promise((resolve) => setTimeout(resolve, 60));
      }
    }

    setImportProgress(null);
    setStagedMidi(null);
  };

  const toggleTrack = (trackIndex: number) => {
    setStagedMidi((prev) => {
      if (!prev) {
        return prev;
      }
      const exists = prev.enabledTracks.includes(trackIndex);
      return {
        ...prev,
        enabledTracks: exists
          ? prev.enabledTracks.filter((idx) => idx !== trackIndex)
          : [...prev.enabledTracks, trackIndex],
      };
    });
  };

  return (
    <Window width={520} height={680}>
      <Window.Content scrollable>
        <input
          ref={fileInputRef}
          type="file"
          accept=".mid,.midi"
          style={{ display: 'none' }}
          onChange={handleFileChange}
        />
        <Section>
          <Button
            icon="file"
            content="Start new song"
            disabled={!!importProgress}
            onClick={() => {
              setStagedMidi(null);
              setParseError(null);
              act('newsong');
            }}
          />
          <Button
            ml={1}
            icon="file-import"
            content="Import song"
            disabled={!!importProgress}
            onClick={() => act('import')}
          />
          <Button
            ml={1}
            icon="music"
            content="Import MIDI (.mid)"
            disabled={!!importProgress}
            onClick={handleOpenMidiPicker}
          />
          {!!parseError && (
            <NoticeBox mt={1} danger>
              {parseError}
            </NoticeBox>
          )}
        </Section>

        {!!stagedMidi && !!timeline && (
          <Section
            title={`MIDI Import — ${stagedMidi.fileName}`}
            buttons={
              <Button
                icon="times"
                content="Cancel"
                disabled={!!importProgress}
                onClick={() => setStagedMidi(null)}
              />
            }
          >
            <LabeledList>
              <LabeledList.Item label="Tracks">
                {stagedMidi.parsed.tracks
                  .filter((track) => track.noteCount > 0)
                  .map((track) => {
                    const selected = stagedMidi.enabledTracks.includes(
                      track.index,
                    );
                    return (
                      <Button.Checkbox
                        key={track.index}
                        mr={0.5}
                        mb={0.5}
                        checked={selected}
                        disabled={!!importProgress}
                        content={`${track.name} (${track.noteCount}${track.hasDrums ? ', drums' : ''})`}
                        onClick={() => toggleTrack(track.index)}
                      />
                    );
                  })}
              </LabeledList.Item>
              <LabeledList.Item label="Percussion">
                <Button.Checkbox
                  checked={stagedMidi.includeDrums}
                  disabled={!!importProgress}
                  content="Include MIDI Ch 10 drums"
                  onClick={() =>
                    setStagedMidi((prev) =>
                      prev
                        ? { ...prev, includeDrums: !prev.includeDrums }
                        : prev,
                    )
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Octave Shift">
                <Button
                  icon="minus"
                  disabled={
                    !!importProgress || stagedMidi.transposeOctaves <= -3
                  }
                  onClick={() =>
                    setStagedMidi((prev) =>
                      prev
                        ? {
                            ...prev,
                            transposeOctaves: Math.max(
                              -3,
                              prev.transposeOctaves - 1,
                            ),
                          }
                        : prev,
                    )
                  }
                />
                <Box inline mx={1} width="32px" textAlign="center">
                  {stagedMidi.transposeOctaves > 0
                    ? `+${stagedMidi.transposeOctaves}`
                    : stagedMidi.transposeOctaves}
                </Box>
                <Button
                  icon="plus"
                  disabled={!!importProgress || stagedMidi.transposeOctaves >= 3}
                  onClick={() =>
                    setStagedMidi((prev) =>
                      prev
                        ? {
                            ...prev,
                            transposeOctaves: Math.min(
                              3,
                              prev.transposeOctaves + 1,
                            ),
                          }
                        : prev,
                    )
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Preview">
                {timeline.events.length} / {midi.max_events} notes (
                {formatDuration(timeline.durationMs)})
              </LabeledList.Item>
            </LabeledList>
            {(timeline.truncatedByEvents || timeline.truncatedByDuration) && (
              <NoticeBox mt={1}>
                Song exceeds server MIDI limits ({midi.max_events} notes /{' '}
                {formatDuration(midi.max_duration_ms)}) and was truncated.
              </NoticeBox>
            )}
            <Box mt={1}>
              <Button
                icon="upload"
                color="good"
                disabled={timeline.events.length === 0 || !!importProgress}
                content={
                  importProgress
                    ? `Uploading (${importProgress.sent}/${importProgress.total})...`
                    : 'Confirm Import'
                }
                onClick={handleConfirmMidi}
              />
            </Box>
          </Section>
        )}

        {!!show.playback && (
          <Section title="Player">
            {!!midi.loaded && (
              <NoticeBox mb={1} info>
                MIDI loaded: <b>{midi.name}</b> ({midi.note_count} notes,{' '}
                {formatDuration(midi.duration_ms)})
              </NoticeBox>
            )}
            <LabeledList>
              <LabeledList.Item label="Playback">
                <Button
                  selected={!!playback.playing}
                  content="Play"
                  onClick={() => act('play', { value: 1 })}
                />
                <Button
                  selected={!playback.playing}
                  content="Stop"
                  onClick={() => act('play', { value: 0 })}
                />
              </LabeledList.Item>
              <LabeledList.Item label="Autorepeat">
                <Button
                  selected={!!playback.autorepeat}
                  content="On"
                  onClick={() => act('autorepeat', { value: 1 })}
                />
                <Button
                  selected={!playback.autorepeat}
                  content="Off"
                  onClick={() => act('autorepeat', { value: 0 })}
                />
              </LabeledList.Item>
              <LabeledList.Item label="Wait">
                <Button
                  selected={!!playback.wait}
                  content="On"
                  onClick={() => act('wait', { value: 1 })}
                />
                <Button
                  selected={!playback.wait}
                  content="Off"
                  onClick={() => act('wait', { value: 0 })}
                />
              </LabeledList.Item>
            </LabeledList>
          </Section>
        )}

        <Section title="Basic options">
          <LabeledList>
            <LabeledList.Item label="Volume">
              <Button
                content="--"
                onClick={() => act('volume', { value: -10 })}
              />
              <Button
                content="-"
                onClick={() => act('volume', { value: -1 })}
              />
              <Box inline width="120px" mx={0.5}>
                <ProgressBar
                  value={basic_options.volume}
                  minValue={0}
                  maxValue={100}
                />
              </Box>
              <Button content="+" onClick={() => act('volume', { value: 1 })} />
              <Button
                content="++"
                onClick={() => act('volume', { value: 10 })}
              />
            </LabeledList.Item>
            <LabeledList.Item label="Instrument">
              <Button
                content={basic_options.cur_instrument}
                onClick={() => act('instrument')}
              />
            </LabeledList.Item>
            {midi.loaded ? (
              <LabeledList.Item label="Speed">
                <Button
                  icon="minus"
                  onClick={() => act('midi_speed', { value: -0.05 })}
                />
                <Box inline mx={1} width="48px" textAlign="center">
                  {Math.round(midi.speed * 100)}%
                </Box>
                <Button
                  icon="plus"
                  onClick={() => act('midi_speed', { value: 0.05 })}
                />
                <Button
                  ml={1}
                  content="100%"
                  disabled={Math.round(midi.speed * 100) === 100}
                  onClick={() => act('midi_speed', { reset: 1 })}
                />
              </LabeledList.Item>
            ) : (
              <LabeledList.Item label="BPM">
                <Button
                  icon="minus"
                  onClick={() => act('tempo', { value: 1 })}
                />
                <Box inline mx={1} width="40px" textAlign="center">
                  {basic_options.bpm}
                </Box>
                <Button
                  icon="plus"
                  onClick={() => act('tempo', { value: -1 })}
                />
              </LabeledList.Item>
            )}
            <LabeledList.Item label="Transposition">
              <Button
                icon="minus"
                onClick={() => act('transposition', { value: -1 })}
              />
              <Box inline mx={1} width="20px" textAlign="center">
                {basic_options.transposition}
              </Box>
              <Button
                icon="plus"
                onClick={() => act('transposition', { value: 1 })}
              />
            </LabeledList.Item>
            <LabeledList.Item label="Octave (min)">
              <Button
                icon="minus"
                onClick={() => act('min_octave', { value: -1 })}
              />
              <Box inline mx={1} width="20px" textAlign="center">
                {basic_options.octave_range.min}
              </Box>
              <Button
                icon="plus"
                onClick={() => act('min_octave', { value: 1 })}
              />
            </LabeledList.Item>
            <LabeledList.Item label="Octave (max)">
              <Button
                icon="minus"
                onClick={() => act('max_octave', { value: -1 })}
              />
              <Box inline mx={1} width="20px" textAlign="center">
                {basic_options.octave_range.max}
              </Box>
              <Button
                icon="plus"
                onClick={() => act('max_octave', { value: 1 })}
              />
            </LabeledList.Item>
          </LabeledList>
        </Section>

        <Section title="Sustain">
          <LabeledList>
            <LabeledList.Item label="Exponential decay">
              <Button
                selected={!sustain.linear_decay_active}
                content="On"
                onClick={() => act('decay', { value: 0 })}
              />
              <Button
                selected={!!sustain.linear_decay_active}
                content="Off"
                onClick={() => act('decay', { value: 1 })}
              />
            </LabeledList.Item>
            {!!sustain.linear_decay_active && (
              <LabeledList.Item label="Sustain timer">
                <Button
                  content="--"
                  onClick={() => act('sustain_timer', { value: -10 })}
                />
                <Button
                  content="-"
                  onClick={() => act('sustain_timer', { value: -1 })}
                />
                <Box inline mx={1} width="40px" textAlign="center">
                  {sustain.sustain_timer}
                </Box>
                <Button
                  content="+"
                  onClick={() => act('sustain_timer', { value: 1 })}
                />
                <Button
                  content="++"
                  onClick={() => act('sustain_timer', { value: 10 })}
                />
              </LabeledList.Item>
            )}
            {!sustain.linear_decay_active && (
              <LabeledList.Item label="Exponential coefficient">
                <Box inline mr={1}>
                  {sustain.soft_coeff}
                </Box>
                <Button content="Change" onClick={() => act('soft_coeff')} />
              </LabeledList.Item>
            )}
          </LabeledList>
        </Section>

        <Section title="Advanced options">
          {!!show.custom_env_options && !!show.env_settings && (
            <Button
              fluid
              mb={0.5}
              icon="cogs"
              content="Open virtual environment editor"
              onClick={() => act('show_env_editor')}
            />
          )}
          <Button
            fluid
            mb={0.5}
            icon="wave-square"
            content="Open echo editor"
            onClick={() => act('show_echo_editor')}
          />
          <Button
            fluid
            mb={0.5}
            icon="music"
            content="Open song editor"
            disabled={!!midi.loaded}
            tooltip={
              midi.loaded
                ? 'Song editor is only available for text sheets'
                : undefined
            }
            onClick={() => act('show_song_editor')}
          />
          <Button
            fluid
            icon="volume-down"
            selected={!!advanced_options.apply_echo}
            content={advanced_options.apply_echo ? 'Echo: On' : 'Echo: Off'}
            onClick={() =>
              act('echo', { value: advanced_options.apply_echo ? 0 : 1 })
            }
          />
          {!!show.env_settings && (
            <Box mt={1}>
              <Box bold mb={0.5}>
                Virtual environment
              </Box>
              {advanced_options.all_environments.map((envName, i) => {
                const isSelected =
                  advanced_options.selected_environment === envName;
                const isCustom = envName === 'Custom';
                const customLocked =
                  isCustom && !isSelected && !advanced_options.can_use_custom;
                return (
                  <Button
                    key={envName}
                    mb={0.25}
                    mr={0.25}
                    selected={isSelected}
                    disabled={customLocked}
                    content={envName}
                    onClick={() => act('select_env', { value: i - 1 })}
                  />
                );
              })}
            </Box>
          )}
        </Section>

        <Section title="Status">
          <LabeledList>
            <LabeledList.Item label="Channels Used (this instrument)">
              {status.max_channels - status.channels} / {status.max_channels}
            </LabeledList.Item>
            <LabeledList.Item label="Active Events (this instrument)">
              {status.events} / {status.max_events}
            </LabeledList.Item>
          </LabeledList>
          <Button
            mt={1}
            icon="info-circle"
            content="Open usage info (station-wide)"
            onClick={() => act('show_usage')}
          />
        </Section>
      </Window.Content>
    </Window>
  );
};
