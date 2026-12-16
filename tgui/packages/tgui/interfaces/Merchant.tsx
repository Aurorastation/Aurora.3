import { Box, Button, LabeledList, NoticeBox, Section } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { capitalizeAll } from 'tgui-core/string';
import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';

export type MerchantData = {
  temp: string;
  mode: BooleanLike;
  last_comms: string;
  pad: BooleanLike;
  bank: number;

  traderName: string;
  origin: string;
  hailed: BooleanLike;
  trades: string[] | null;
};

export const Merchant = (props) => {
  const { act, data } = useBackend<MerchantData>();

  return (
    <NtosWindow resizable width={900} height={600}>
      <NtosWindow.Content scrollable>
        {data.temp ? <TempWindow /> : data.mode ? <ModeWindow /> : <MainMenu />}
      </NtosWindow.Content>
    </NtosWindow>
  );
};

export const ModeWindow = (props) => {
  const { act, data } = useBackend<MerchantData>();

  return (
    <Section
      title={`Orion Express Goods Trading (Balance: ${data.bank}电)`}
      buttons={
        <>
          <Button
            icon="arrow-left"
            onClick={() => act('PRG_scroll', { PRG_scroll: 'left' })}
          />
          <Button icon="home" onClick={() => act('PRG_main_menu')} />
          <Button
            icon="arrow-right"
            onClick={() => act('PRG_scroll', { PRG_scroll: 'right' })}
          />
        </>
      }
    >
      <Box fontSize={1.5} bold>
        {data.traderName}
      </Box>
      Signal Origin: {data.origin}
      {data.last_comms ? <Box italic>{data.last_comms}</Box> : ''}
      {data.hailed ? <Hailed /> : <NotHailed />}
    </Section>
  );
};

export const Hailed = (props) => {
  const { act, data } = useBackend<MerchantData>();

  return (
    <Section>
      {data.trades ? (
        <Section
          title="Communications"
          buttons={
            <Button icon="arrow-left" onClick={() => act('PRG_show_trades')} />
          }
        >
          {data.trades.map((trade, index) => (
            <Section key={index}>
              <Box fontSize={1.5} textAlign="center" bold>
                {capitalizeAll(trade)}
              </Box>
              <Box>
                <Button
                  content="Trade"
                  onClick={() =>
                    act('PRG_offer_item', {
                      PRG_offer_item: index,
                    })
                  }
                />
                <Button
                  content="Money"
                  onClick={() =>
                    act('PRG_offer_money_for_item', {
                      PRG_offer_money_for_item: index,
                    })
                  }
                />
                <Button
                  content="Ask Cost"
                  onClick={() =>
                    act('PRG_how_much_do_you_want', {
                      PRG_how_much_do_you_want: index,
                    })
                  }
                />
                <Button
                  content="Bulk"
                  onClick={() =>
                    act('PRG_bulk_money_for_item', {
                      PRG_bulk_money_for_item: index,
                    })
                  }
                />
              </Box>
            </Section>
          ))}
        </Section>
      ) : (
        <Section title="Communications">
          <Box>
            <Button content="Trade" onClick={() => act('PRG_show_trades')} />
            <Button content="Sell Items" onClick={() => act('PRG_sell_items')} />
            <Button content="Compliment" onClick={() => act('PRG_compliment')} />
            <Button content="Insult" onClick={() => act('PRG_insult')} />
            <Button
              content="Information"
              onClick={() => act('PRG_what_do_you_want')}
            />
          </Box>
          <LabeledList>
            <LabeledList.Item label="Bribe">
              <Button
                content="100电"
                tooltip="This will pay them an amount of credits to stay in the sector longer."
                onClick={() => act('PRG_bribe', { PRG_bribe: 100 })}
              />
              <Button
                content="500电"
                tooltip="This will pay them an amount of credits to stay in the sector longer."
                onClick={() => act('PRG_bribe', { PRG_bribe: 500 })}
              />
              <Button
                content="1000电"
                tooltip="This will pay them an amount of credits to stay in the sector longer."
                onClick={() => act('PRG_bribe', { PRG_bribe: 1000 })}
              />
            </LabeledList.Item>
          </LabeledList>
        </Section>
      )}
    </Section>
  );
};

export const NotHailed = (props) => {
  const { act, data } = useBackend<MerchantData>();

  return (
    <Section title="Communications">
      <Button content="Hail" onClick={() => act('PRG_hail')} />
    </Section>
  );
};

export const MainMenu = (props) => {
  const { act, data } = useBackend<MerchantData>();

  return (
    <Section title={`Orion Express Trade Interface (Balance: ${data.bank}电)`}>
      <Box>
        <Button
          content="Open Communications"
          onClick={() => act('PRG_merchant_list')}
        />
        <Button
          content="Test Fire"
          tooltip="This will test fire your transponder."
          onClick={() => act('PRG_test_fire')}
        />
        <Button content="Connect Pad" onClick={() => act('PRG_connect_pad')} />
        <Button
          content="Deposit Credits"
          onClick={() => act('PRG_transfer_to_bank')}
        />
        <Button content="Retrieve Credits" onClick={() => act('PRG_get_money')} />
      </Box>
      <LabeledList>
        <LabeledList.Item label="Pad Status">
          {data.pad ? 'Connected' : 'Not Connected'}
        </LabeledList.Item>
      </LabeledList>
      {!!data.last_comms && <NoticeBox>{data.last_comms}</NoticeBox>}
    </Section>
  );
};

export const TempWindow = (props) => {
  const { act, data } = useBackend<MerchantData>();

  return (
    <Section
      title="Orion Express Trade Services"
      buttons={
        <Button
          content="Continue"
          icon="play"
          onClick={() => act('PRG_continue')}
        />
      }
    >
      <NoticeBox>{data.temp}</NoticeBox>
    </Section>
  );
};
