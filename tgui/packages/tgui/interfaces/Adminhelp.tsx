import { useState } from 'react';
import { Button, Stack, TextArea } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

export const Adminhelp = () => {
  const { act } = useBackend();
  const [ahelpMessage, setAhelpMessage] = useState('');

  return (
    <Window title="Create Adminhelp" theme="admin" height={300} width={500}>
      <Window.Content
        style={{
          backgroundImage: 'none',
        }}
      >
        <Stack vertical fill>
          <Stack.Item grow>
            <TextArea
              autoFocus
              height="100%"
              fluid
              placeholder="Admin help"
              onChange={setAhelpMessage}
            />
          </Stack.Item>
          <Stack.Item>
            <Button
              color="good"
              fluid
              textAlign="center"
              onClick={() => act('ahelp', { message: ahelpMessage })}
            >
              Submit
            </Button>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
