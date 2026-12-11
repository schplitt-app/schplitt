import { describe, expect, it } from 'vitest';

import { formatIban, normalizeIban, normalizeWero, paypalMeLink, paypalMeName } from './payee.js';

describe('paypalMeName', () => {
	it('takes a name or the own link', () => {
		for (const input of [
			'AliceA1',
			' AliceA1 ',
			'paypal.me/AliceA1',
			'https://paypal.me/AliceA1',
			'http://www.paypal.me/AliceA1/',
			'https://www.PayPal.Me/AliceA1/12.50EUR',
			'https://paypal.me/AliceA1?country.x=DE&locale.x=de_DE',
			'paypal.me/AliceA1#top'
		]) {
			expect(paypalMeName(input), input).toBe('AliceA1');
		}
		expect(paypalMeLink('AliceA1')).toBe('https://paypal.me/AliceA1');
	});

	it('refuses other addresses and names', () => {
		for (const input of [
			'',
			'paypal.me/',
			'https://evil.example/paypal.me/AliceA1',
			'https://paypal.me.evil.example/AliceA1',
			'https://www.paypal.com/paypalme/AliceA1',
			'Alice A',
			'abcdefghijklmnopqrstu'
		]) {
			expect(paypalMeName(input), input).toBeNull();
		}
	});
});

describe('normalizeIban', () => {
	it('checks length and check digits', () => {
		expect(normalizeIban('de89 3704 0044 0532 0130 00')).toBe('DE89370400440532013000');
		expect(normalizeIban('GB82 WEST 1234 5698 7654 32')).toBe('GB82WEST12345698765432');
		for (const input of [
			'',
			'DE88370400440532013000',
			'DE8937040044053201300',
			'XX89370400440532013000'
		]) {
			expect(normalizeIban(input), input).toBeNull();
		}
		expect(formatIban('DE89370400440532013000')).toBe('DE89 3704 0044 0532 0130 00');
	});
});

describe('normalizeWero', () => {
	it('takes international numbers and addresses', () => {
		expect(normalizeWero('+49 170 1234567')).toBe('+491701234567');
		expect(normalizeWero('0049 (170) 123-45.67')).toBe('+491701234567');
		expect(normalizeWero('+49 (0)170 1234567')).toBe('+491701234567');
		expect(normalizeWero('alice@example.org')).toBe('alice@example.org');
		for (const input of [
			'0170 1234567',
			'+49 170 abc',
			'+123456',
			'alice@',
			'alice@example',
			'a b@example.org'
		]) {
			expect(normalizeWero(input), input).toBeNull();
		}
	});
});
