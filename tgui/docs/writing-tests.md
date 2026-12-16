## Bun tests

TGUI uses Bun's test runner. Create a file ending in `.test.ts`, `.spec.ts`,
or `.test.tsx` alongside the code being tested, and import the test helpers:

```ts
import { expect, test } from 'bun:test';

test('something', () => {
	expect('a').toBe('a');
});
```

Run `bun tgui:test` from the `tgui` directory, or use the `tgui-test` build target
from the repository root. Refer to [README](../README.md) for platform-specific
commands.

For examples, see [redux.test.ts](../packages/common/redux.test.ts) and
[StripMenu.test.tsx](../packages/tgui/__mocks__/StripMenu.test.tsx).

Read more about the runner in the [Bun test documentation](https://bun.sh/docs/test).

UI tests can use React Testing Library. The test configuration preloads
[happydom.ts](../happydom.ts), which registers Happy DOM and the shared TGUI mocks.
