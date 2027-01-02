import { Dropdown, Input, NumberInput, Stack } from 'tgui-core/components';

import { useBackend } from '../../backend';
import {
  type GeneratorProps,
  GeneratorTypes,
  GeneratorTypesNoVectors,
  P_DATA_GENERATOR,
  type ParticleUIData,
  RandToNumber,
  RandTypes,
} from './data';

function parseColorBound(value: string): string | number[] | undefined {
  const text = value.trim();
  if (/^#(?:[0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$/i.test(text)) {
    return text;
  }
  if (text.startsWith('list(') && text.endsWith(')')) {
    const entries = text.slice(5, -1).split(',');
    if (
      [9, 12, 16, 20].includes(entries.length) &&
      entries.every((entry) => entry.trim() && Number.isFinite(Number(entry)))
    ) {
      return entries.map(Number);
    }
  }
  return undefined;
}

export const GeneratorListEntry = (props: GeneratorProps) => {
  const { act } = useBackend<ParticleUIData>();
  const { var_name, generator, allow_vectors } = props;
  // omits generators that are not allowed with certain vars
  const allowed_generators = allow_vectors
    ? GeneratorTypes
    : GeneratorTypesNoVectors;
  const type = generator ? generator[0] : 'num';
  const calcA = generator?.[1] ?? 'list(0,0,0)';
  const calcB = generator?.[2] ?? 'list(1,1,1)';
  const rand_type = generator?.[3] ?? 'UNIFORM_RAND';
  const colorGenerator = type === 'color';
  const colorA = colorGenerator && parseColorBound(calcA) ? calcA : '#000000';
  const colorB = colorGenerator && parseColorBound(calcB) ? calcB : '#FFFFFF';
  const distribution = RandToNumber[rand_type] ?? RandToNumber.UNIFORM_RAND;
  const editColors = (start: string, end: string, rand = distribution) => {
    const startColor = parseColorBound(start);
    const endColor = parseColorBound(end);
    if (startColor && endColor) {
      act('edit', {
        var: var_name,
        var_mod: P_DATA_GENERATOR,
        new_value: ['color', startColor, endColor, rand],
      });
    }
  };
  let A;
  let B;
  if (calcA.search('list') === -1) {
    // standard num
    A = parseFloat(calcA);
  } else {
    // it's a list so let's check what's inside
    A = calcA.replace('list(', '');
    A = A.replace(')', '');
    A = A.split(',');
    A = A.map((x) => parseFloat(x));
  }

  if (calcB.search('list') === -1) {
    // standard num
    B = parseFloat(calcB);
  } else {
    // it's a list so let's check what's inside
    B = calcB.replace('list(', '');
    B = B.replace(')', '');
    B = B.split(',');
    B = B.map((x) => parseFloat(x));
  }
  return (
    <>
      <Stack.Item>
        <Dropdown
          options={allowed_generators}
          selected={type}
          onSelected={(e) => {
            if (e === 'color') {
              editColors(colorA, colorB);
              return;
            }
            act('edit', {
              var: var_name,
              var_mod: P_DATA_GENERATOR,
              new_value: [
                e,
                colorGenerator ? 0 : A,
                colorGenerator ? 1 : B,
                distribution,
              ],
            });
          }}
          width="130px"
        />
      </Stack.Item>
      <Stack.Item>
        A:
        {colorGenerator ? (
          <Input
            width="85px"
            value={colorA}
            onBlur={(value) => editColors(value, colorB)}
          />
        ) : typeof A === 'number' ? (
          <NumberInput
            animated
            tickWhileDragging
            value={A}
            minValue={0}
            step={1}
            onChange={(value) =>
              act('edit', {
                var: var_name,
                var_mod: P_DATA_GENERATOR,
                new_value: [type, value, B, RandToNumber[rand_type]],
              })
            }
            maxValue={Infinity}
          />
        ) : (
          <>
            <NumberInput
              animated
              tickWhileDragging
              value={A[0]}
              step={1}
              onChange={(value) =>
                act('edit', {
                  var: var_name,
                  var_mod: P_DATA_GENERATOR,
                  new_value: [
                    type,
                    [value, A[1], A[2]],
                    B,
                    RandToNumber[rand_type],
                  ],
                })
              }
              minValue={-Infinity}
              maxValue={Infinity}
            />
            <NumberInput
              animated
              tickWhileDragging
              value={A[1]}
              step={1}
              onChange={(value) =>
                act('edit', {
                  var: var_name,
                  var_mod: P_DATA_GENERATOR,
                  new_value: [type, [A[0], value, A[2]], B, rand_type],
                })
              }
              minValue={-Infinity}
              maxValue={Infinity}
            />
            <NumberInput
              animated
              tickWhileDragging
              value={A[2]}
              step={1}
              onChange={(value) =>
                act('edit', {
                  var: var_name,
                  var_mod: P_DATA_GENERATOR,
                  new_value: [type, [A[0], A[1], value], B, rand_type],
                })
              }
              minValue={-Infinity}
              maxValue={Infinity}
            />
          </>
        )}
      </Stack.Item>
      <Stack.Item>
        B:
        {colorGenerator ? (
          <Input
            width="85px"
            value={colorB}
            onBlur={(value) => editColors(colorA, value)}
          />
        ) : typeof B === 'number' ? (
          <NumberInput
            animated
            tickWhileDragging
            value={B}
            step={1}
            onChange={(value) =>
              act('edit', {
                var: var_name,
                var_mod: P_DATA_GENERATOR,
                new_value: [type, A, value, RandToNumber[rand_type]],
              })
            }
            minValue={-Infinity}
            maxValue={Infinity}
          />
        ) : (
          <>
            <NumberInput
              animated
              tickWhileDragging
              value={B[0]}
              step={1}
              onChange={(value) =>
                act('edit', {
                  var: var_name,
                  var_mod: P_DATA_GENERATOR,
                  new_value: [
                    type,
                    A,
                    [value, B[1], B[2]],
                    RandToNumber[rand_type],
                  ],
                })
              }
              minValue={-Infinity}
              maxValue={Infinity}
            />
            <NumberInput
              animated
              tickWhileDragging
              value={B[1]}
              step={1}
              onChange={(value) =>
                act('edit', {
                  var: var_name,
                  var_mod: P_DATA_GENERATOR,
                  new_value: [
                    type,
                    A,
                    [B[0], value, B[2]],
                    RandToNumber[rand_type],
                  ],
                })
              }
              minValue={-Infinity}
              maxValue={Infinity}
            />
            <NumberInput
              animated
              tickWhileDragging
              value={B[2]}
              step={1}
              onChange={(value) =>
                act('edit', {
                  var: var_name,
                  var_mod: P_DATA_GENERATOR,
                  new_value: [
                    type,
                    A,
                    [B[0], B[1], value],
                    RandToNumber[rand_type],
                  ],
                })
              }
              minValue={-Infinity}
              maxValue={Infinity}
            />
          </>
        )}
      </Stack.Item>
      <Stack.Item>
        <Dropdown
          options={RandTypes}
          selected={rand_type}
          onSelected={(value) => {
            if (colorGenerator) {
              editColors(colorA, colorB, RandToNumber[value]);
              return;
            }
            act('edit', {
              var: var_name,
              var_mod: P_DATA_GENERATOR,
              new_value: [type, A, B, RandToNumber[value]],
            });
          }}
          width="130px"
        />
      </Stack.Item>
    </>
  );
};
