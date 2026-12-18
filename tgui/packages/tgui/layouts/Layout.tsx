/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

import { useEffect, useLayoutEffect, useRef } from 'react';
import type { Box } from 'tgui-core/components';
import { addScrollableNode, removeScrollableNode } from 'tgui-core/events';
import { classes } from 'tgui-core/react';
import { computeBoxClassName, computeBoxProps } from 'tgui-core/ui';

type BoxProps = React.ComponentProps<typeof Box>;

type Props = Partial<{
  theme: string;
}> &
  BoxProps;

// CSS opacity alone cannot expose the map behind a native browser window.
export function windowAlpha() {
  const value = getComputedStyle(document.documentElement).getPropertyValue('--window-opacity');
  const opacity = parseFloat(value);
  return Number.isFinite(opacity) ? Math.round(255 * Math.min(1, Math.max(0, opacity))) : 255;
}

export function Layout(props: Props) {
  const { className, theme = 'scc', children, ...rest } = props;

  const themeClass = `theme-${theme}`;

  useLayoutEffect(() => {
    const root = document.documentElement;
    root.className = themeClass;
    const alpha = windowAlpha();
    if (alpha === 255) return;
    Byond.winset(Byond.windowId, { alpha });
    return () => {
      Byond.winset(Byond.windowId, { alpha: 255 });
    };
  }, [themeClass]);

  return (
    <div className={themeClass}>
      <div
        className={classes(['Layout', className, computeBoxClassName(rest)])}
        {...computeBoxProps(rest)}
      >
        {children}
      </div>
    </div>
  );
}

type ContentProps = Partial<{
  scrollable: boolean;
}> &
  BoxProps;

function LayoutContent(props: ContentProps) {
  const { className, scrollable, children, ...rest } = props;
  const node = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const self = node.current;

    if (self && scrollable) {
      addScrollableNode(self);
    }
    return () => {
      if (self && scrollable) {
        removeScrollableNode(self);
      }
    };
  }, []);

  return (
    <div
      className={classes([
        'Layout__content',
        scrollable && 'Layout__content--scrollable',
        className,
        computeBoxClassName(rest),
      ])}
      ref={node}
      {...computeBoxProps(rest)}
    >
      {children}
    </div>
  );
}

Layout.Content = LayoutContent;
