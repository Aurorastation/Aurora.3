import DOMPurify from 'dompurify';

/** Chat needs game links and inline formatting, but never executable HTML. */
export function sanitizeChatHtml(html: string): string {
  return DOMPurify.sanitize(html, {
    USE_PROFILES: { html: true },
    FORBID_TAGS: ['style', 'form', 'input', 'button', 'textarea', 'select'],
    // Chat links may only use BYOND Topics or HTTPS.
    ALLOWED_URI_REGEXP: /^(?:byond:\/\/\?|https:\/\/)/i,
  });
}
