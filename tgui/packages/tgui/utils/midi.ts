export type MidiTrackInfo = {
  index: number;
  name: string;
  noteCount: number;
  hasDrums: boolean;
  onlyDrums: boolean;
  program: number | null;
};

export type ParsedMidiNote = {
  startMs: number;
  note: number;
  durationMs: number;
  velocity: number;
  trackIndex: number;
  channel: number;
};

export type ParsedMidi = {
  format: number;
  tracks: MidiTrackInfo[];
  notes: ParsedMidiNote[];
  durationMs: number;
};

export type MidiTimelineOptions = {
  enabledTrackIndices: number[];
  includeDrums: boolean;
  transposeSemitones: number;
  maxEvents: number;
  maxDurationMs: number;
  dedupWindowMs?: number;
  maxPolyphonyPerWindow?: number;
};

export type MidiEventTuple = [
  startMs: number,
  note: number,
  durationMs: number,
  velocity: number,
];

export type BuiltMidiTimeline = {
  events: MidiEventTuple[];
  totalMatchingNotes: number;
  durationMs: number;
  truncatedByEvents: boolean;
  truncatedByDuration: boolean;
};

type TempoChange = {
  tick: number;
  order: number;
  usPerQuarter: number;
};

type RawNoteSpan = {
  startTick: number;
  endTick: number;
  note: number;
  velocity: number;
  trackIndex: number;
  channel: number;
};

type OpenNote = {
  startTick: number;
  velocity: number;
  sustained: boolean;
};

type TempoSegment = {
  startTick: number;
  startUs: number;
  usPerTick: number;
};

const DEFAULT_US_PER_QUARTER = 500_000; // 120 BPM
const MIN_NOTE_DURATION_MS = 25;
const MAX_NOTE_DURATION_MS = 10_000;

function readAscii(view: DataView, offset: number, length: number): string {
  let out = '';
  for (let i = 0; i < length; i++) {
    out += String.fromCharCode(view.getUint8(offset + i));
  }
  return out;
}

function decodeTrackName(bytes: Uint8Array): string {
  let out = '';
  for (let i = 0; i < bytes.length; i++) {
    const code = bytes[i];
    if (code >= 32 && code <= 126) {
      out += String.fromCharCode(code);
    }
  }
  return out.trim();
}

function readVlq(
  view: DataView,
  startOffset: number,
  endOffset: number,
): { value: number; nextOffset: number } {
  let value = 0;
  let offset = startOffset;
  for (let i = 0; i < 4; i++) {
    if (offset >= endOffset) {
      throw new Error('Unexpected end of MIDI track while reading VLQ');
    }
    const byte = view.getUint8(offset++);
    value = (value << 7) | (byte & 0x7f);
    if ((byte & 0x80) === 0) {
      return { value, nextOffset: offset };
    }
  }
  throw new Error('Invalid MIDI variable-length quantity');
}

function buildTempoSegments(
  tempoChanges: TempoChange[],
  division: number,
): (tick: number) => number {
  if ((division & 0x8000) !== 0) {
    const fpsRaw = (division >> 8) & 0xff;
    const fpsSigned = fpsRaw >= 128 ? fpsRaw - 256 : fpsRaw;
    const fps = fpsSigned === -29 ? 29.97 : Math.abs(fpsSigned) || 24;
    const ticksPerFrame = (division & 0xff) || 1;
    const msPerTick = 1000 / (fps * ticksPerFrame);
    return (tick: number) => tick * msPerTick;
  }

  const ticksPerQuarter = division || 480;
  const sorted = [...tempoChanges].sort((a, b) =>
    a.tick !== b.tick ? a.tick - b.tick : a.order - b.order,
  );

  // Deduplicate same-tick tempo events by keeping the latest one at each tick.
  const compacted: TempoChange[] = [];
  for (const entry of sorted) {
    const last = compacted[compacted.length - 1];
    if (last && last.tick === entry.tick) {
      last.usPerQuarter = entry.usPerQuarter;
    } else {
      compacted.push({ ...entry });
    }
  }

  if (compacted.length === 0 || compacted[0].tick > 0) {
    compacted.unshift({
      tick: 0,
      order: -1,
      usPerQuarter: DEFAULT_US_PER_QUARTER,
    });
  }

  const segments: TempoSegment[] = [];
  let accUs = 0;
  for (let i = 0; i < compacted.length; i++) {
    const cur = compacted[i];
    if (i > 0) {
      const prev = segments[i - 1];
      accUs = prev.startUs + (cur.tick - prev.startTick) * prev.usPerTick;
    }
    segments.push({
      startTick: cur.tick,
      startUs: accUs,
      usPerTick: cur.usPerQuarter / ticksPerQuarter,
    });
  }

  return (tick: number) => {
    let lo = 0;
    let hi = segments.length - 1;
    while (lo < hi) {
      const mid = (lo + hi + 1) >> 1;
      if (segments[mid].startTick <= tick) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    const seg = segments[lo];
    return (seg.startUs + (tick - seg.startTick) * seg.usPerTick) / 1000;
  };
}

function closeChannelNote(
  activeByChannel: Map<number, Map<number, OpenNote>>,
  channel: number,
  note: number,
  endTick: number,
  trackIndex: number,
  outSpans: RawNoteSpan[],
  fromNoteOff: boolean,
  sustainDown: boolean[],
): void {
  const chMap = activeByChannel.get(channel);
  const open = chMap?.get(note);
  if (!open) {
    return;
  }
  if (fromNoteOff && sustainDown[channel]) {
    open.sustained = true;
    return;
  }
  chMap!.delete(note);
  outSpans.push({
    startTick: open.startTick,
    endTick: Math.max(open.startTick, endTick),
    note,
    velocity: open.velocity,
    trackIndex,
    channel,
  });
}

function releaseSustainedNotes(
  activeByChannel: Map<number, Map<number, OpenNote>>,
  channel: number,
  tick: number,
  trackIndex: number,
  outSpans: RawNoteSpan[],
  includeNonSustained: boolean,
): void {
  const chMap = activeByChannel.get(channel);
  if (!chMap) {
    return;
  }
  for (const [note, open] of chMap.entries()) {
    if (includeNonSustained || open.sustained) {
      chMap.delete(note);
      outSpans.push({
        startTick: open.startTick,
        endTick: Math.max(open.startTick, tick),
        note,
        velocity: open.velocity,
        trackIndex,
        channel,
      });
    }
  }
}

export function parseMidi(buffer: ArrayBuffer): ParsedMidi {
  const view = new DataView(buffer);
  if (view.byteLength < 14) {
    throw new Error('File is too small to be a valid MIDI file');
  }
  if (readAscii(view, 0, 4) !== 'MThd') {
    throw new Error('Missing MThd header (not a Standard MIDI File)');
  }

  const headerLength = view.getUint32(4, false);
  if (headerLength < 6 || 8 + headerLength > view.byteLength) {
    throw new Error('Invalid MIDI header length');
  }

  const format = view.getUint16(8, false);
  if (format !== 0 && format !== 1) {
    throw new Error(
      `Unsupported MIDI format (${format}). Only Format 0 and Format 1 MIDI files are supported.`,
    );
  }
  const declaredTracks = view.getUint16(10, false);
  const division = view.getUint16(12, false);

  let offset = 8 + headerLength;
  const tempoChanges: TempoChange[] = [];
  const rawNotes: RawNoteSpan[] = [];
  const tracks: MidiTrackInfo[] = [];

  let tempoOrder = 0;
  let trackIndex = 0;

  while (offset + 8 <= view.byteLength && trackIndex < declaredTracks) {
    const chunkId = readAscii(view, offset, 4);
    const chunkLen = view.getUint32(offset + 4, false);
    offset += 8;

    const chunkEnd = Math.min(offset + chunkLen, view.byteLength);
    if (chunkId !== 'MTrk') {
      offset = chunkEnd;
      continue;
    }

    const activeByChannel = new Map<number, Map<number, OpenNote>>();
    const sustainDown = new Array<boolean>(16).fill(false);
    let trackName = '';
    let trackProgram: number | null = null;
    let trackNoteCount = 0;
    let hasDrums = false;
    let hasMelodic = false;

    let cursor = offset;
    let absTick = 0;
    let runningStatus = 0;

    while (cursor < chunkEnd) {
      const delta = readVlq(view, cursor, chunkEnd);
      absTick += delta.value;
      cursor = delta.nextOffset;
      if (cursor >= chunkEnd) {
        break;
      }

      let status = view.getUint8(cursor);
      if (status < 0x80) {
        if (runningStatus === 0) {
          break;
        }
        status = runningStatus;
      } else {
        cursor++;
        if (status < 0xf0) {
          runningStatus = status;
        } else if (status === 0xf0 || status === 0xf7 || status === 0xff) {
          runningStatus = 0;
        }
      }

      if (status === 0xff) {
        if (cursor >= chunkEnd) {
          break;
        }
        const metaType = view.getUint8(cursor++);
        const metaLen = readVlq(view, cursor, chunkEnd);
        cursor = metaLen.nextOffset;
        const metaEnd = Math.min(cursor + metaLen.value, chunkEnd);

        if (metaType === 0x03 && !trackName) {
          const bytes = new Uint8Array(buffer, cursor, metaEnd - cursor);
          trackName = decodeTrackName(bytes);
        } else if (metaType === 0x51 && metaEnd - cursor === 3) {
          const usPerQuarter =
            (view.getUint8(cursor) << 16) |
            (view.getUint8(cursor + 1) << 8) |
            view.getUint8(cursor + 2);
          if (usPerQuarter > 0) {
            tempoChanges.push({
              tick: absTick,
              order: tempoOrder++,
              usPerQuarter,
            });
          }
        } else if (metaType === 0x2f) {
          cursor = chunkEnd;
          break;
        }

        cursor = metaEnd;
        continue;
      }

      if (status === 0xf0 || status === 0xf7) {
        const sysexLen = readVlq(view, cursor, chunkEnd);
        cursor = Math.min(sysexLen.nextOffset + sysexLen.value, chunkEnd);
        continue;
      }

      const eventType = status & 0xf0;
      const channel = status & 0x0f;

      if (eventType === 0xc0 || eventType === 0xd0) {
        if (cursor >= chunkEnd) {
          break;
        }
        const data1 = view.getUint8(cursor++) & 0x7f;
        if (eventType === 0xc0 && channel !== 9 && trackProgram === null) {
          trackProgram = data1;
        }
        continue;
      }

      if (cursor + 1 >= chunkEnd) {
        break;
      }
      const data1 = view.getUint8(cursor++) & 0x7f;
      const data2 = view.getUint8(cursor++) & 0x7f;

      if (eventType === 0x80 || (eventType === 0x90 && data2 === 0)) {
        closeChannelNote(
          activeByChannel,
          channel,
          data1,
          absTick,
          trackIndex,
          rawNotes,
          true,
          sustainDown,
        );
      } else if (eventType === 0x90) {
        closeChannelNote(
          activeByChannel,
          channel,
          data1,
          absTick,
          trackIndex,
          rawNotes,
          false,
          sustainDown,
        );
        let chMap = activeByChannel.get(channel);
        if (!chMap) {
          chMap = new Map<number, OpenNote>();
          activeByChannel.set(channel, chMap);
        }
        chMap.set(data1, {
          startTick: absTick,
          velocity: data2,
          sustained: false,
        });
        trackNoteCount++;
        if (channel === 9) {
          hasDrums = true;
        } else {
          hasMelodic = true;
        }
      } else if (eventType === 0xb0) {
        if (data1 === 64) {
          const isDown = data2 >= 64;
          if (sustainDown[channel] && !isDown) {
            releaseSustainedNotes(
              activeByChannel,
              channel,
              absTick,
              trackIndex,
              rawNotes,
              false,
            );
          }
          sustainDown[channel] = isDown;
        } else if (data1 === 120 || data1 === 123) {
          releaseSustainedNotes(
            activeByChannel,
            channel,
            absTick,
            trackIndex,
            rawNotes,
            true,
          );
        }
      }
    }

    for (const channel of activeByChannel.keys()) {
      releaseSustainedNotes(
        activeByChannel,
        channel,
        absTick,
        trackIndex,
        rawNotes,
        true,
      );
    }

    tracks.push({
      index: trackIndex,
      name: trackName || `Track ${trackIndex + 1}`,
      noteCount: trackNoteCount,
      hasDrums,
      onlyDrums: hasDrums && !hasMelodic,
      program: trackProgram,
    });

    trackIndex++;
    offset = chunkEnd;
  }

  const tickToMs = buildTempoSegments(tempoChanges, division);
  let maxEndMs = 0;

  const notes: ParsedMidiNote[] = rawNotes
    .map((span) => {
      const startMs = Math.max(0, Math.round(tickToMs(span.startTick)));
      const endMs = Math.max(startMs, Math.round(tickToMs(span.endTick)));
      const durationMs = Math.min(
        MAX_NOTE_DURATION_MS,
        Math.max(MIN_NOTE_DURATION_MS, endMs - startMs),
      );
      if (startMs + durationMs > maxEndMs) {
        maxEndMs = startMs + durationMs;
      }
      return {
        startMs,
        note: span.note,
        durationMs,
        velocity: span.velocity,
        trackIndex: span.trackIndex,
        channel: span.channel,
      };
    })
    .sort((a, b) =>
      a.startMs !== b.startMs ? a.startMs - b.startMs : a.note - b.note,
    );

  return {
    format,
    tracks,
    notes,
    durationMs: maxEndMs,
  };
}

const DEFAULT_DEDUP_WINDOW_MS = 25;
const DEFAULT_POLYPHONY_WINDOW_MS = 50;
const DEFAULT_MAX_POLYPHONY_PER_WINDOW = 10;

export function buildMidiTimeline(
  parsed: ParsedMidi,
  options: MidiTimelineOptions,
): BuiltMidiTimeline {
  const enabledTracks = new Set(options.enabledTrackIndices);
  const dedupWindowMs = options.dedupWindowMs ?? DEFAULT_DEDUP_WINDOW_MS;
  const maxPolyphony =
    options.maxPolyphonyPerWindow ?? DEFAULT_MAX_POLYPHONY_PER_WINDOW;

  let totalMatchingNotes = 0;
  let truncatedByDuration = false;

  // Step 1: filter & deduplicate identical pitches within dedupWindowMs.
  const candidates: MidiEventTuple[] = [];
  const lastPitchIndex = new Map<number, number>();

  for (const note of parsed.notes) {
    if (!enabledTracks.has(note.trackIndex)) {
      continue;
    }
    if (!options.includeDrums && note.channel === 9) {
      continue;
    }
    const transposed = note.note + options.transposeSemitones;
    if (transposed < 0 || transposed > 127) {
      continue;
    }

    totalMatchingNotes++;

    if (note.startMs > options.maxDurationMs) {
      truncatedByDuration = true;
      continue;
    }

    if (dedupWindowMs > 0) {
      const prevIdx = lastPitchIndex.get(transposed);
      if (prevIdx !== undefined) {
        const prev = candidates[prevIdx];
        if (note.startMs - prev[0] <= dedupWindowMs) {
          if (
            note.velocity > prev[3] ||
            (note.velocity === prev[3] && note.durationMs > prev[2])
          ) {
            candidates[prevIdx] = [
              prev[0],
              transposed,
              Math.max(prev[2], note.durationMs),
              note.velocity,
            ];
          }
          continue;
        }
      }
    }

    lastPitchIndex.set(transposed, candidates.length);
    candidates.push([note.startMs, transposed, note.durationMs, note.velocity]);
  }

  // Step 2: cap polyphony per 50ms bucket, keeping the loudest notes.
  const thinned: MidiEventTuple[] = [];
  if (maxPolyphony > 0) {
    let bucketStart = 0;
    let bucket: MidiEventTuple[] = [];
    const flushBucket = () => {
      if (bucket.length === 0) {
        return;
      }
      if (bucket.length > maxPolyphony) {
        bucket.sort((a, b) =>
          b[3] !== a[3] ? b[3] - a[3] : b[2] - a[2],
        );
        bucket = bucket.slice(0, maxPolyphony);
        bucket.sort((a, b) => (a[0] !== b[0] ? a[0] - b[0] : a[1] - b[1]));
      }
      thinned.push(...bucket);
      bucket = [];
    };

    for (const ev of candidates) {
      const evBucket = Math.floor(ev[0] / DEFAULT_POLYPHONY_WINDOW_MS);
      if (bucket.length > 0 && evBucket !== bucketStart) {
        flushBucket();
      }
      bucketStart = evBucket;
      bucket.push(ev);
    }
    flushBucket();
  } else {
    thinned.push(...candidates);
  }

  // Step 3: enforce maxEvents cap.
  const truncatedByEvents = thinned.length > options.maxEvents;
  const events = truncatedByEvents ? thinned.slice(0, options.maxEvents) : thinned;

  let durationMs = 0;
  for (const ev of events) {
    if (ev[0] + ev[2] > durationMs) {
      durationMs = ev[0] + ev[2];
    }
  }

  return {
    events,
    totalMatchingNotes,
    durationMs,
    truncatedByEvents,
    truncatedByDuration,
  };
}

export function encodeMidiChunk(
  events: MidiEventTuple[],
  startIndex: number,
  count: number,
): string {
  const slice = events.slice(startIndex, startIndex + count);
  return slice.map((ev) => `${ev[0]}:${ev[1]}:${ev[2]}:${ev[3]}`).join(';');
}
