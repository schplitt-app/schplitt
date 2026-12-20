import { describe, expect, it } from 'vitest';

import { browserName, report } from './about.js';

const FIREFOX = 'Mozilla/5.0 (X11; Linux x86_64; rv:140.0) Gecko/20100101 Firefox/140.0';
const CHROME =
	'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36';

describe('browserName', () => {
	it.each([
		[FIREFOX, 'Firefox 140, Linux'],
		[CHROME, 'Chrome 143, Windows'],
		[`${CHROME} Edg/143.0.0.0`, 'Edge 143, Windows'],
		[
			'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/29.0 Chrome/136.0.0.0 Mobile Safari/537.36',
			'Samsung Internet 29, Android'
		],
		[
			'Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.1 Mobile/15E148 Safari/604.1',
			'Safari 26.1, iOS'
		],
		[
			'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.1 Safari/605.1.15',
			'Safari 26.1, macOS'
		]
	])('reads %s', (userAgent, name) => {
		expect(browserName(userAgent)).toBe(name);
	});

	it('keeps what it does not know', () => {
		expect(browserName('Lynx/2.9')).toBe('Lynx/2.9');
	});
});

describe('report', () => {
	it('names both versions and the browser', () => {
		const lines = report('0.1.0', FIREFOX).split('\n');
		expect(lines[0]).toMatch(/^Schplitt web: \d+\.\d+\.\d+/);
		expect(lines.slice(1)).toEqual([
			'Server: 0.1.0',
			'Browser: Firefox 140, Linux',
			`User agent: ${FIREFOX}`
		]);
	});

	it('says so if the server does not tell its version', () => {
		expect(report(null, FIREFOX)).toContain('Server: unknown');
	});
});
