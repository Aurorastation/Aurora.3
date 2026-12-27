/**
 * Uses DOMPurify to purify/sanitise HTML.
 */

import DOMPurify from 'dompurify';

// Default values
const defTag = [
  'b',
  'blockquote',
  'br',
  'center',
  'code',
  'dd',
  'del',
  'div',
  'dl',
  'dt',
  'em',
  'font',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'hr',
  'i',
  'ins',
  'li',
  'menu',
  'ol',
  'p',
  'pre',
  'span',
  'strong',
  'table',
  'tbody',
  'td',
  'th',
  'thead',
  'tfoot',
  'tr',
  'u',
  'ul',
];

// Advanced HTML tags that we can trust admins (but not players) with
const advTag = ['img'];

// Background is here because it accepts image urls
const defAttr = ['class', 'style', 'background'];

// Attributes emitted by pencode2html. Record text is HTML-encoded before
// papercode is expanded, so these cannot be supplied as raw HTML by players.
const paperTag = defTag.concat('img');
const paperAttr = [
  'border',
  'cellpadding',
  'cellspacing',
  'class',
  'color',
  'face',
  'size',
  'src',
  'style',
];

/**
 * Feed it a string and it should spit out a sanitized version.
 *
 * @param input - Input HTML string to sanitize
 * @param advHtml - Flag to enable/disable advanced HTML
 * @param tags - List of allowed HTML tags
 * @param forbidAttr - List of forbidden HTML attributes
 * @param advTags - List of advanced HTML tags allowed for trusted sources
 */
export function sanitizeText(
  input: string,
  advHtml = false,
  tags = defTag,
  forbidAttr = defAttr,
  advTags = advTag,
) {
  // This is VERY important to think first if you NEED
  // the tag you put in here. We are pushing all this
  // though dangerouslySetInnerHTML and even though
  // the default DOMPurify kills javascript, it doesn't
  // kill href links or such
  if (advHtml) {
    tags = tags.concat(advTags);
    forbidAttr = [];
  }
  return DOMPurify.sanitize(input, {
    ALLOWED_TAGS: tags,
    FORBID_ATTR: forbidAttr,
  });
}

const analyzerClasses = new Set([
  'scan_notice',
  'scan_warning',
  'scan_danger',
  'scan_red',
  'scan_green',
  'scan_blue',
  'scan_orange',
  'scan_orange_danger',
  'warning',
  'danger',
  'good',
  'bad',
  'average',
  'notice',
  'icon',
  'icon-bandaged',
  'icon-salved',
  'icon-misc',
]);

/** Preserve scanner status highlighting and optional treatment icons. */
export function sanitizeAnalyzerText(
  input: string,
  allowImages = false,
): string {
  const fragment = DOMPurify.sanitize(input, {
    ALLOWED_TAGS: [
      'b',
      'strong',
      'i',
      'em',
      'u',
      'span',
      'font',
      'br',
      ...(allowImages ? ['img'] : []),
    ],
    ALLOWED_ATTR: ['class', 'color', 'size', 'face', 'src', 'alt'],
    ALLOW_DATA_ATTR: false,
    ALLOW_ARIA_ATTR: false,
    RETURN_DOM_FRAGMENT: true,
  });
  if (!fragment) {
    return '';
  }
  for (const element of fragment.querySelectorAll('[class]')) {
    const classes = Array.from(element.classList).filter((name) =>
      analyzerClasses.has(name),
    );
    if (classes.length) {
      element.setAttribute('class', classes.join(' '));
    } else {
      element.removeAttribute('class');
    }
  }
  const container = document.createElement('div');
  container.appendChild(fragment);
  return container.innerHTML;
}

/** Sanitizes the constrained HTML generated from player-authored papercode. */
export function sanitizePaperText(input: string) {
  return DOMPurify.sanitize(input, {
    ALLOWED_TAGS: paperTag,
    ALLOWED_ATTR: paperAttr,
  });
}
