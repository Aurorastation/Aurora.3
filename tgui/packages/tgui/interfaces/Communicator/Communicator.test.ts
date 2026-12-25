import { describe, expect, it } from 'bun:test';

import { FilterContacts, FormatAddress, SortUsersByName } from './helpers';

describe('Communicator helpers', () => {
  it('searches names and partial numbers across group separators', () => {
    const contacts = [
      { address: 'fc00:abcd:1234:0001', username: 'Security Stan' },
      { address: 'fc00:0000:0000:0002', username: 'Medical' },
    ];
    for (const query of [' STAN ', 'CD:12', 'cd12']) {
      expect(FilterContacts(contacts, query)).toEqual([contacts[0]]);
    }
    expect(FilterContacts(contacts, 'unknown')).toEqual([]);
    expect(FilterContacts(contacts, ' ')).toEqual(contacts);
  });

  it('formats every alphanumeric communicator number character', () => {
    expect(FormatAddress('FC00-call-HOME-z9!')).toBe('fc00:call:home:z9');
  });

  it('limits communicator numbers to four groups', () => {
    expect(FormatAddress('fc00123456789012overflow')).toBe(
      'fc00:1234:5678:9012',
    );
  });

  it('sorts contacts without mutating backend data', () => {
    const contacts = [
      { address: 'fc00:0000:0000:0002', username: 'Zulu' },
      { address: 'fc00:0000:0000:0001', username: 'Alpha' },
    ];
    const sorted = SortUsersByName(contacts);

    expect(sorted.map((contact) => contact.username)).toEqual([
      'Alpha',
      'Zulu',
    ]);
    expect(contacts[0].username).toBe('Zulu');
  });
});
