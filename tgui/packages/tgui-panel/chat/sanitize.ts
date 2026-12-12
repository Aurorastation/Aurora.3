import DOMPurify from 'dompurify';

const chatLinkPattern =
  /^(?:byond:\/\/(?:\?|winset\?command=(?:vote|Changelog)$)|https:\/\/)/i;
const chatImagePattern =
  /^(?:https:\/\/|[a-z0-9_][a-z0-9_.-]*\.(?:png|gif|jpe?g|webp)$|data:image\/(?:png|gif|jpeg|webp);base64,[a-z0-9+/=]+$)/i;

/** Chat needs game links and inline formatting, but never executable HTML. */
export function sanitizeChatHtml(html: string): string {
  const fragment = DOMPurify.sanitize(html, {
    USE_PROFILES: { html: true },
    FORBID_TAGS: ['style', 'form', 'input', 'button', 'textarea', 'select'],
    FORBID_ATTR: ['srcset', 'background', 'ping'],
    // Local raster assets must still load with BYOND's non-CDN transport.
    // Anchors receive the narrower link policy below.
    ALLOWED_URI_REGEXP:
      /^(?:byond:\/\/(?:\?|winset\?command=(?:vote|Changelog)$)|https:\/\/|[a-z0-9_][a-z0-9_.-]*\.(?:png|gif|jpe?g|webp)$)/i,
    RETURN_DOM_FRAGMENT: true,
  });
  if (!fragment) {
    return '';
  }
  for (const anchor of fragment.querySelectorAll('[href]')) {
    if (!chatLinkPattern.test(anchor.getAttribute('href') || '')) {
      anchor.removeAttribute('href');
    }
  }
  // BYOND links must only run on clicks, never as automatic resource loads.
  for (const element of fragment.querySelectorAll('[src], [poster]')) {
    for (const attribute of ['src', 'poster']) {
      const source = element.getAttribute(attribute);
      if (source && !chatImagePattern.test(source)) {
        element.removeAttribute(attribute);
      }
    }
  }
  const container = document.createElement('div');
  container.appendChild(fragment);
  return container.innerHTML;
}
