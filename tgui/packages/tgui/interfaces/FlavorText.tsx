import { Box, Divider, Section, Stack } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

export type FlavorTextData = {
  flavor_text: string;
  portrait_url?: string;
  ooc_flavor_text?: string;
};

// Credits to https://www.js-craft.io/blog/react-detect-url-text-convert-link
// for this Linkify code
const Linkify = ({ text }) => {
  const isUrl = (word) => {
    const urlPattern =
      /^(http:\/\/www\.|https:\/\/www\.|http:\/\/|https:\/\/)?[a-z0-9]+([-.]{1}[a-z0-9]+)*\.[a-z]{2,5}(:[0-9]{1,5})?(\/.*)?$/gm;
    return word.match(urlPattern);
  };

  const addMarkup = (word) => {
    return isUrl(word) ? `<a href="${word}">${word}</a>` : word;
  };

  const words = text.split(' ');
  const formatedWords = words.map((w, i) => addMarkup(w));
  const html = formatedWords.join(' ');
  /* biome-ignore lint/security/noDangerouslySetInnerHtml: Is sanitized by DOMPurify. */
  return <Box key={text} dangerouslySetInnerHTML={{ __html: html }} />;
};

const FlavorTextBody = ({ text }: { text?: string }) =>
  text ? (
    text.split('\n').map((line, index) =>
      line ? (
        <Box key={index}>
          <Linkify text={line} />
          <Divider />
        </Box>
      ) : null,
    )
  ) : (
    <Box color="label">No flavor text provided.</Box>
  );

export const FlavorText = (props) => {
  const { data } = useBackend<FlavorTextData>();
  const hasPortrait = !!data.portrait_url?.trim();
  const hasOocNotes = !!data.ooc_flavor_text?.trim();

  return (
    <Window>
      <Window.Content>
        <Stack fill>
          {(hasPortrait || hasOocNotes) && (
            <Stack.Item basis="320px" shrink={0}>
              <Stack vertical fill>
                {hasPortrait && (
                  <Stack.Item>
                    <Section title="Character Artwork">
                      <img
                        alt="Character artwork"
                        src={data.portrait_url}
                        style={{
                          display: 'block',
                          margin: '0 auto',
                          maxHeight: '300px',
                          maxWidth: '100%',
                        }}
                      />
                    </Section>
                  </Stack.Item>
                )}
                {hasOocNotes && (
                  <Stack.Item grow>
                    <Section title="OOC Notes" fill scrollable>
                      <FlavorTextBody text={data.ooc_flavor_text} />
                    </Section>
                  </Stack.Item>
                )}
              </Stack>
            </Stack.Item>
          )}
          <Stack.Item grow>
            <Section title="Flavor Text" fill scrollable>
              <FlavorTextBody text={data.flavor_text} />
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
