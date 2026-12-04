// Runs when the app starts, before anything asks for the locale.

import { registerLanguageStrategy } from '#lib/features/appearance/language.js';

registerLanguageStrategy();
