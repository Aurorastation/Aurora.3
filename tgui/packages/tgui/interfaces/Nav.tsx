import { useState } from 'react';
import { Button, NoticeBox, Section, Table, Tabs } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { Starmap, type StarmapData } from './common/Starmap';

export type NavData = {
  sector: string;
  sector_info: string;
  ship_coord_x: number;
  ship_coord_y: number;
  accel: number;
  heading: number;
  direction: number;
  speed: number;
  ETAnext: number;
  viewing: BooleanLike;
  starmap_x: number;
  starmap_y: number;
  starmap: StarmapData | null;
  starmap_error: string | null;
};

const bearing_unbounded = (x, y) => {
  let res = 0;
  res = Math.atan2(x, y); // radians
  res = (res * 180) / 3.14; // convert to degrees
  res = (res + 360.0) % 360.0;
  res = Math.round(res);
  return res;
};

const FlightSection = (act, data) => (
  <Section
    title="Flight Data"
    buttons={
      <Button
        content={`Sector Map View ${data.viewing ? 'Engaged' : 'Disengaged'}`}
        onClick={() => act('viewing')}
      />
    }
  >
    <Table>
      <Table.Row>
        <Table.Cell>ETA to Next Grid:</Table.Cell>
        <Table.Cell>{data.ETAnext}</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Speed:</Table.Cell>
        <Table.Cell>{data.speed} Gm/h</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Acceleration:</Table.Cell>
        <Table.Cell>{data.accel} Gm/h</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Heading:</Table.Cell>
        <Table.Cell>
          {bearing_unbounded(data.ship_speed_x, data.ship_speed_y)}°
        </Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Direction:</Table.Cell>
        <Table.Cell>{data.direction}°</Table.Cell>
      </Table.Row>
    </Table>
  </Section>
);

const NavSection = (act, data) => (
  <Section title="Navigation Data">
    <Table>
      <Table.Row>
        <Table.Cell>Location:</Table.Cell>
        <Table.Cell>{data.sector}</Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Coordinates:</Table.Cell>
        <Table.Cell>
          {data.ship_coord_x} : {data.ship_coord_y}
        </Table.Cell>
      </Table.Row>
      <Table.Row>
        <Table.Cell>Scan Data:</Table.Cell>
        <Table.Cell>{data.sector_info}</Table.Cell>
      </Table.Row>
    </Table>
  </Section>
);
export const Nav = (props) => {
  const { act, data } = useBackend<NavData>();
  const [tab, setTab] = useState<'flight' | 'starmap'>('flight');

  return (
    <NtosWindow resizable>
      <NtosWindow.Content scrollable>
        <Tabs>
          <Tabs.Tab
            icon="compass"
            selected={tab === 'flight'}
            onClick={() => setTab('flight')}
          >
            Flight
          </Tabs.Tab>
          <Tabs.Tab
            icon="map"
            selected={tab === 'starmap'}
            onClick={() => setTab('starmap')}
          >
            Starmap
          </Tabs.Tab>
        </Tabs>
        {tab === 'flight' && (
          <>
            {FlightSection(act, data)}
            {NavSection(act, data)}
          </>
        )}
        {tab === 'starmap' &&
          (data.starmap ? (
            <Starmap
              starmap={data.starmap}
              position={[data.starmap_x, data.starmap_y]}
            />
          ) : (
            <NoticeBox danger>
              Starmap data unavailable.
              {data.starmap_error ? ` ${data.starmap_error}` : ''}
            </NoticeBox>
          ))}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
