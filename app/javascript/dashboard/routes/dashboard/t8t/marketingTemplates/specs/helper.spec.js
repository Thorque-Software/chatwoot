import { describe, it, expect } from 'vitest';
import {
  buildTemplatePayload,
  extractVariables,
  validateTemplate,
} from '../helper';

const validForm = {
  name: 'promo_verano',
  language: 'es_AR',
  parameter_format: 'named',
  header_text: 'Oferta',
  body_text: 'Hola {{nombre}}, aprovechá {{descuento}}.',
  footer_text: 'Respondé BAJA',
  examples: { nombre: 'Ana', descuento: '20%' },
  buttons: [
    {
      type: 'QUICK_REPLY',
      text: 'Quiero',
      url: '',
      phone_number: '',
      example: '',
    },
    {
      type: 'URL',
      text: 'Ver',
      url: 'https://example.com/promo',
      phone_number: '',
      example: '',
    },
  ],
};

describe('marketing templates helper', () => {
  it('extracts unique variables in order', () => {
    expect(
      extractVariables('Hola {{nombre}} y {{nombre}}, tenés {{otro}}')
    ).toEqual(['nombre', 'otro']);
  });

  it('validates and builds a named template payload', () => {
    expect(validateTemplate(validForm)).toEqual([]);

    expect(buildTemplatePayload(validForm)).toEqual({
      name: 'promo_verano',
      language: 'es_AR',
      parameter_format: 'named',
      header_text: 'Oferta',
      body_text: 'Hola {{nombre}}, aprovechá {{descuento}}.',
      footer_text: 'Respondé BAJA',
      examples: { nombre: 'Ana', descuento: '20%' },
      buttons: [
        {
          type: 'QUICK_REPLY',
          text: 'Quiero',
          url: '',
          phone_number: '',
          example: '',
        },
        {
          type: 'URL',
          text: 'Ver',
          url: 'https://example.com/promo',
          phone_number: '',
          example: '',
        },
      ],
    });
  });

  it('flags Meta validation errors', () => {
    const errors = validateTemplate({
      ...validForm,
      name: 'Promo Verano',
      parameter_format: 'positional',
      body_text: '{{1}} Hola {{3}}',
      examples: {},
      buttons: [
        {
          type: 'QUICK_REPLY',
          text: 'Uno',
          url: '',
          phone_number: '',
          example: '',
        },
        {
          type: 'URL',
          text: 'Dos',
          url: 'https://example.com',
          phone_number: '',
          example: '',
        },
        {
          type: 'QUICK_REPLY',
          text: 'Tres',
          url: '',
          phone_number: '',
          example: '',
        },
      ],
    }).map(error => error.key);

    expect(errors).toContain('name_invalid');
    expect(errors).toContain('variable_order');
    expect(errors).toContain('variable_edge');
    expect(errors).toContain('examples_required');
    expect(errors).toContain('buttons_grouping');
  });

  it('rejects header and footer variables and invalid URL variables', () => {
    const errors = validateTemplate({
      ...validForm,
      parameter_format: 'positional',
      header_text: 'Hola {{1}}',
      body_text: 'Tenés {{1}} nuevos',
      examples: { 1: 'tres' },
      buttons: [
        {
          type: 'URL',
          text: 'Ver',
          url: 'https://example.com/{{promo}}',
          phone_number: '',
          example: 'x',
        },
      ],
    }).map(error => error.key);

    expect(errors).toContain('header_variables');
    expect(errors).toContain('button_url_variables');
  });
});
