import { describe, expect, it } from 'vitest';

import { rateToSend, type RateInput } from './exchange-rates';

const found: RateInput['ecb'] = {
	status: 'found',
	rate: { from: 'USD', to: 'EUR', rate: '0.9', publishedOn: '2026-10-30' }
};

const usd: RateInput = {
	from: 'USD',
	to: 'EUR',
	date: '2026-11-01',
	manual: false,
	text: '',
	ecb: found
};

describe('rateToSend', () => {
	it('sends none in the base currency', () => {
		expect(rateToSend({ ...usd, from: 'EUR', manual: true })).toEqual({ ok: true, rate: null });
	});

	it('leaves the ECB rate to the server', () => {
		expect(rateToSend(usd)).toEqual({ ok: true, rate: null });
	});

	it('sends a typed rate, normalised, and needs it to be valid', () => {
		expect(rateToSend({ ...usd, manual: true, text: '0,92' })).toEqual({ ok: true, rate: '0.92' });
		expect(rateToSend({ ...usd, manual: true, text: 'x' })).toEqual({ ok: false });
	});

	it('needs a typed rate without an ECB rate', () => {
		expect(rateToSend({ ...usd, ecb: { status: 'none' } })).toEqual({ ok: false });
		expect(rateToSend({ ...usd, ecb: { status: 'failed' }, text: '1.1' })).toEqual({
			ok: true,
			rate: '1.1'
		});
	});

	it('keeps a stored ECB rate while currency and day stay', () => {
		const stored = { currency: 'USD', date: '2026-11-01', rate: '0.8812', source: 'ecb' } as const;
		expect(rateToSend({ ...usd, stored })).toEqual({ ok: true, rate: '0.8812' });
		expect(rateToSend({ ...usd, stored, date: '2026-11-02' })).toEqual({ ok: true, rate: null });
		expect(rateToSend({ ...usd, stored, from: 'CHF' })).toEqual({ ok: true, rate: null });
	});
});
