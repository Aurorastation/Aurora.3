import {
  Box,
  Button,
  Collapsible,
  Divider,
  Flex,
  LabeledList,
  NoticeBox,
  Section,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
import { departmentColor } from './common/departmentClass';

export type IDData = {
  station_name: string;
  assignments: BooleanLike;
  have_id_slot: BooleanLike;
  have_printer: BooleanLike;
  authenticated: BooleanLike;
  centcom_access: BooleanLike;

  has_id: BooleanLike;
  id_account_number: number;
  id_rank: string;
  id_owner: string;
  id_name: string;

  all_centcom_access: Access[];
  regions: Region[];

  captain_title?: string;
  job_sections: { department: string; label: string; jobs: Job[] }[];
  centcom_jobs: string[];
};

type Access = {
  desc: string;
  ref: string;
  allowed: BooleanLike;
};

type Region = {
  name: string;
  accesses: Access[];
};

type Job = {
  rank: string;
  title: string;
};

export const IDCardModification = (props) => {
  const { act, data } = useBackend<IDData>();

  return (
    <NtosWindow resizable width={650} height={700}>
      <NtosWindow.Content scrollable>
        <Section title="Identification Input">
          {!data.has_id ? (
            <NoticeBox>Please insert an ID to continue.</NoticeBox>
          ) : (
            ''
          )}
          <LabeledList>
            <LabeledList.Item label="Target Identity">
              <Button
                content={data.has_id ? data.id_name : '------'}
                icon="credit-card"
                onClick={() => act('eject')}
              />
            </LabeledList.Item>
          </LabeledList>
          {data.has_id && data.authenticated ? <AccessModification /> : ''}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};

export const AccessModification = (props) => {
  const { act, data } = useBackend<IDData>();

  return (
    <Section title="Access Modification">
      <LabeledList>
        <LabeledList.Item label="Registered Name">
          <Button
            content={data.id_owner}
            icon="edit"
            onClick={() => act('edit', { name: 1 })}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Idris Bank Account Number">
          <Button
            content={
              data.id_account_number === 0
                ? 'Unregistered'
                : data.id_account_number
            }
            icon="edit"
            onClick={() => act('edit', { account: 1 })}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Suspend">
          <Button
            icon="gavel"
            color="red"
            onClick={() => act('suspend')}
            disabled={data.id_rank === 'Suspended'}
          />
        </LabeledList.Item>
      </LabeledList>
      <Section title="Assignments">
        <Collapsible className="Collapse" open>
          <LabeledList>
            <LabeledList.Item label="Custom" labelColor="white">
              {data.captain_title && (
                <Button
                  content={data.captain_title}
                  color="blue"
                  disabled={data.id_rank === data.captain_title}
                  onClick={() => act('assign', { assign_target: 'Captain' })}
                />
              )}
              <Button
                content="Custom"
                color="white"
                onClick={() => act('assign', { assign_target: 'Custom' })}
              />
            </LabeledList.Item>
            {data.job_sections.map((section) => (
              <LabeledList.Item
                key={section.department}
                label={section.label}
                labelColor={departmentColor(section.department)}
              >
                {section.jobs.map((job) => (
                  <Button
                    key={job.rank}
                    content={job.title}
                    color={departmentColor(section.department)}
                    onClick={() => act('assign', { assign_target: job.rank })}
                    disabled={data.id_rank === job.title}
                  />
                ))}
              </LabeledList.Item>
            ))}
            {data.centcom_access ? (
              <LabeledList.Item label="Central Command" labelColor="yellow">
                {data.centcom_jobs.map((job) => (
                  <Button
                    key={job}
                    content={job}
                    color="yellow"
                    onClick={() => act('assign', { assign_target: job })}
                    disabled={data.id_rank === job}
                  />
                ))}
              </LabeledList.Item>
            ) : (
              ''
            )}
          </LabeledList>
        </Collapsible>
      </Section>
      <Section title="Access Regions">
        <Flex wrap="wrap" justify="space-between" grow={1} align="end">
          {!data.centcom_access &&
            data.regions.map((region) => (
              <Flex.Item key={region.name}>
                <Box fontSize={1.5} bold>
                  {region.name}
                </Box>
                {region.accesses.map((access) => (
                  <Button
                    key={access.ref}
                    content={access.desc}
                    selected={access.allowed}
                    onClick={() =>
                      act('access', {
                        access_target: access.ref,
                        allowed: access.allowed,
                      })
                    }
                  />
                ))}
                <Divider />
              </Flex.Item>
            ))}
          {data.centcom_access && data.all_centcom_access.length ? (
            <Flex.Item>
              {' '}
              <Box fontSize={1.5} bold>
                Central Command
              </Box>
              {data.all_centcom_access.map((access) => (
                <Button
                  key={access.ref}
                  content={access.desc}
                  selected={access.allowed}
                  onClick={() =>
                    act('access', {
                      access_target: access.ref,
                      allowed: access.allowed,
                    })
                  }
                />
              ))}
            </Flex.Item>
          ) : (
            ''
          )}
        </Flex>
      </Section>
    </Section>
  );
};
