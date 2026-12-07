import DOMPurify from 'dompurify';

/** Chat needs game links and inline formatting, but never executable HTML. */
export function sanitizeChatHtml(html: string): string {
  return DOMPurify.sanitize(html, {
    USE_PROFILES: { html: true },
    FORBID_TAGS: ['style', 'form', 'input', 'button', 'textarea', 'select'],
    // Keep DOMPurify's safe URL protocols plus BYOND Topic links.
    ALLOWED_URI_REGEXP:
      /^(?:byond:\/\/\?|(?:(?:f|ht)tps?|mailto|tel|callto|sms|cid|xmpp|matrix):|[^a-z]|[a-z+.-]+(?:[^a-z+.\-:]|$))/i,
  });
}
