import fsd from '@feature-sliced/steiger-plugin';
import { defineConfig } from 'steiger';

export default defineConfig([
  ...fsd.configs.recommended,
  {
    // Early in the project most slices have one user; that is expected, not a smell yet.
    rules: { 'fsd/insignificant-slice': 'off' },
  },
]);
