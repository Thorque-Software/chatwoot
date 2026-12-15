export const MAX_NAME = 512;
export const MAX_HEADER = 60;
export const MAX_BODY = 1024;
export const MAX_FOOTER = 60;
export const MAX_BUTTON_TEXT = 25;
export const MAX_URL = 2000;
export const MAX_PHONE = 20;
export const MAX_BUTTONS = 10;

export const NAME_PATTERN = /^[a-z0-9_]+$/;
export const LANGUAGE_PATTERN = /^[a-z]{2,3}(?:_[A-Za-z0-9]{2,8})?$/;
export const PLACEHOLDER_PATTERN = /\{\{([^{}]+)\}\}/g;
export const POSITIONAL_PATTERN = /^[1-9]\d*$/;
export const NAMED_PATTERN = /^[a-z][a-z0-9_]*$/;

export const LANGUAGES = [
  { value: 'es_AR', label: 'Español (Argentina) — es_AR' },
  { value: 'es_ES', label: 'Español (España) — es_ES' },
  { value: 'es_MX', label: 'Español (México) — es_MX' },
  { value: 'es_CO', label: 'Español (Colombia) — es_CO' },
  { value: 'en_US', label: 'English (US) — en_US' },
  { value: 'en_GB', label: 'English (UK) — en_GB' },
  { value: 'pt_BR', label: 'Português (Brasil) — pt_BR' },
  { value: 'pt_PT', label: 'Português (Portugal) — pt_PT' },
];

export const BUTTON_TYPES = ['QUICK_REPLY', 'URL', 'PHONE_NUMBER', 'COPY_CODE'];

export const BUTTON_TYPE_LIMITS = {
  QUICK_REPLY: 10,
  URL: 2,
  PHONE_NUMBER: 1,
  COPY_CODE: 1,
};

export const extractVariables = text =>
  [...String(text || '').matchAll(PLACEHOLDER_PATTERN)].reduce(
    (list, match) => {
      const name = match[1];
      return list.includes(name) ? list : [...list, name];
    },
    []
  );

export const createEmptyButton = () => ({
  type: 'QUICK_REPLY',
  text: '',
  url: '',
  phone_number: '',
  example: '',
});

const validateUrlButton = ({ button, format, add }) => {
  const url = String(button.url || '').trim();
  if (!url) {
    add('button_url_required');
    return;
  }
  if (url.length > MAX_URL) add('button_url_too_long');
  if (!/^https?:\/\/[^\s]+$/i.test(url)) add('button_url_invalid');
  const matches = [...url.matchAll(PLACEHOLDER_PATTERN)];
  if (!matches.length && !/\{\{|\}\}/.test(url)) return;
  const match = url.match(/\{\{([^{}]+)\}\}$/);
  const prefix = match ? url.slice(0, match.index) : url;
  if (
    !match ||
    format !== 'positional' ||
    match[1] !== '1' ||
    prefix.includes('{{') ||
    matches.length > 1
  ) {
    add('button_url_variables');
    return;
  }
  if (!String(button.example || '').trim()) add('button_example_required');
};

const validatePhoneButton = ({ button, add }) => {
  const phone = String(button.phone_number || '').trim();
  if (!phone) add('button_phone_required');
  else if (!/^\+?[0-9]{5,20}$/.test(phone)) add('button_phone_invalid');
};

const validateCopyButton = ({ button, add }) => {
  const example = String(button.example || '').trim();
  if (!example) add('button_example_required');
  else if (example.length > 20) add('button_copy_too_long');
};

const validateButton = ({ button, type, format, add }) => {
  if (!BUTTON_TYPES.includes(type)) {
    add('button_type_invalid');
    return;
  }
  if (type !== 'COPY_CODE') {
    const text = String(button.text || '').trim();
    if (!text) add('button_text_required');
    else if (text.length > MAX_BUTTON_TEXT) add('button_text_too_long');
  }
  if (type === 'URL') validateUrlButton({ button, format, add });
  if (type === 'PHONE_NUMBER') validatePhoneButton({ button, add });
  if (type === 'COPY_CODE') validateCopyButton({ button, add });
};

const validateButtons = ({ buttons, format, add }) => {
  if (buttons.length > MAX_BUTTONS) add('buttons_max');
  const counts = {};
  buttons.forEach(button => {
    const type = String(button.type || '').toUpperCase();
    counts[type] = (counts[type] || 0) + 1;
    validateButton({ button, type, format, add });
  });
  Object.entries(counts).forEach(([type, count]) => {
    const max = BUTTON_TYPE_LIMITS[type];
    if (max && count > max) add('buttons_type_limit', { type, max });
  });
  const quick = buttons.map(
    button => String(button.type || '').toUpperCase() === 'QUICK_REPLY'
  );
  const transitions = quick.reduce(
    (total, value, index) =>
      index > 0 && value !== quick[index - 1] ? total + 1 : total,
    0
  );
  if (transitions > 1) add('buttons_grouping');
};

const validateVariables = ({ body, format, examples, add }) => {
  if (!body) return;
  const variables = extractVariables(body);
  const remainder = body.replace(PLACEHOLDER_PATTERN, '');
  if (remainder.includes('{{') || remainder.includes('}}'))
    add('variable_braces');
  const pattern = format === 'named' ? NAMED_PATTERN : POSITIONAL_PATTERN;
  if (variables.some(name => !pattern.test(name))) add('variable_format');
  if (
    format === 'positional' &&
    variables.join(',') !==
      variables.map((_, index) => String(index + 1)).join(',')
  )
    add('variable_order');
  if (body.startsWith('{{') || body.endsWith('}}')) add('variable_edge');
  const missing = variables.filter(
    name => !String(examples[name] || '').trim()
  );
  if (missing.length)
    add('examples_required', { variables: missing.join(', ') });
};

export const validateTemplate = form => {
  const errors = [];
  const add = (key, params = {}) => errors.push({ key, params });
  const name = String(form.name || '').trim();
  const language = String(form.language || '').trim();
  const header = String(form.header_text || '').trim();
  const body = String(form.body_text || '').trim();
  const footer = String(form.footer_text || '').trim();
  const format = form.parameter_format === 'named' ? 'named' : 'positional';
  const examples = form.examples || {};

  if (!name) add('name_required');
  else if (name.length > MAX_NAME) add('name_too_long', { max: MAX_NAME });
  else if (!NAME_PATTERN.test(name)) add('name_invalid');

  if (!LANGUAGE_PATTERN.test(language)) add('language_invalid');

  if (header.length > MAX_HEADER) add('header_too_long', { max: MAX_HEADER });
  if (/\{\{|\}\}/.test(header)) add('header_variables');
  if (footer.length > MAX_FOOTER) add('footer_too_long', { max: MAX_FOOTER });
  if (/\{\{|\}\}/.test(footer)) add('footer_variables');

  if (!body) add('body_required');
  else if (body.length > MAX_BODY) add('body_too_long', { max: MAX_BODY });

  validateVariables({ body, format, examples, add });
  validateButtons({ buttons: form.buttons || [], format, add });
  return errors;
};

export const buildTemplatePayload = form => {
  const variables = extractVariables(form.body_text);
  const examples = {};
  variables.forEach(name => {
    examples[name] = String((form.examples || {})[name] || '').trim();
  });
  const buttons = (form.buttons || []).map(button => ({
    type: button.type,
    text: String(button.text || '').trim(),
    url: String(button.url || '').trim(),
    phone_number: String(button.phone_number || '').trim(),
    example: String(button.example || '').trim(),
  }));
  return {
    name: String(form.name || '').trim(),
    language: form.language,
    parameter_format: form.parameter_format,
    header_text: String(form.header_text || '').trim(),
    body_text: String(form.body_text || '').trim(),
    footer_text: String(form.footer_text || '').trim(),
    examples,
    buttons,
  };
};
